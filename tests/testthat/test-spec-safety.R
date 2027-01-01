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

test_that("a spec read from JSON sets mark_halfeye(normalize =) only to one of its choices", {
  d <- data.frame(g = rep(c("a", "b"), each = 20), v = rnorm(40))
  j <- spec_to_json(vplot(d) |> mark_halfeye(x = g, y = v, normalize = "xy"))
  expect_identical(
    spec_from_json(j, data = d)@layers[[1]]@stat_params$normalize,
    "xy"
  )
  for (bad in c('"bogus"', "99", "true", '["all","groups"]')) {
    expect_error(
      spec_from_json(sub('"xy"', bad, j, fixed = TRUE), data = d),
      class = "vellumplot_unsafe_spec",
      info = bad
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

test_that("a key that a reader would match by its prefix is refused", {
  pts <- list(x = list(field = "wt"), y = list(field = "mpg"))
  layers <- list(
    list(mark = "fun", params = list(funX = "nlevels", n = 2)),
    list(mark = "fun", params = list(fun = "dnorm", argsX = list(sd = 1))),
    list(
      mark = "point",
      stat = "aggregate",
      stat_params = list(funX = "zz_fn")
    ),
    list(
      mark = "point",
      stat = "summary",
      stat_params = list(fun.minX = "zz_fn")
    ),
    list(
      mark = "point",
      stat = "summary",
      stat_params = list(fun.maxX = "zz_fn")
    ),
    list(
      mark = "point",
      stat = "summary",
      stat_params = list(fun.argsX = list(na.action = "zz_fn"))
    ),
    list(
      mark = "point",
      stat = "qq",
      stat_params = list(distributionX = "zz_fn")
    ),
    list(
      mark = "signif",
      stat = "signif",
      stat_params = list(methodX = "zz_fn")
    ),
    list(
      mark = "smooth",
      stat = "smooth",
      stat_params = list(method = "lm", formulaX = "y ~ zz_fn(x)")
    ),
    list(
      mark = "smooth",
      stat = "smooth",
      stat_params = list(
        method = "lm",
        formulaX = list(.formula = "y ~ zz_fn(x)")
      )
    ),
    list(
      mark = "smooth",
      stat = "smooth",
      stat_params = list(method = "glm", method.argsX = list(family = "zz_fn"))
    ),
    list(mark = "point", stat_paramsX = list(fun = "zz_fn"))
  )
  for (layer in layers) {
    layer$encoding <- pts
    expect_error(
      from_spec(unsafe_spec(layer)),
      class = "vellumplot_unsafe_spec",
      info = paste(
        names(c(layer$params, layer$stat_params, layer)),
        collapse = " "
      )
    )
  }
  channels <- list(
    list(exprX = "zz_fn(wt)"),
    list(fieldX = "wt"),
    list(
      field = "cyl",
      condition = list(selection = "s", if_falseX = "zz_fn(1)")
    )
  )
  for (ch in channels) {
    spec <- unsafe_spec(list(encoding = list(x = ch, y = list(field = "mpg"))))
    expect_error(from_spec(spec), class = "vellumplot_unsafe_spec")
  }
  for (side in c("rowsX", "colsX")) {
    facet <- list(type = "grid")
    facet[[side]] <- list("zz_fn(cyl)")
    spec <- unsafe_spec(list(encoding = pts), extra = list(facet = facet))
    expect_error(from_spec(spec), class = "vellumplot_unsafe_spec", info = side)
  }
})

test_that("a facet expression cannot reach a namespace, even past the check", {
  skip_if_not_installed("jsonlite")
  json <- '{"version":"1","data":{"name":"data","columns":["x","y","g"],
   "values":{"x":[1,2,3,4],"y":[1,3,2,5],"g":["a","a","b","b"]}},
   "layers":[{"mark":"point","encoding":{"x":{"field":"x"},"y":{"field":"y"}}}],
   "facet":{"type":"wrap","colsX":["base::casefold(g, upper = TRUE)"]}}'
  expect_error(spec_from_json(json), class = "vellumplot_unsafe_spec")
  sandbox <- vellumplot:::.spec_sandbox()
  expect_false(exists("::", envir = sandbox))
  expect_false(exists("list", envir = sandbox))
  expect_error(eval(quote(base::casefold("g", upper = TRUE)), sandbox))
  fenv <- vellumplot:::.spec_formula_env()
  expect_false(exists("::", envir = fenv))
  expect_false(exists(":::", envir = fenv))
})

test_that("a namespaced basis function is read as its bare name in the formula sandbox", {
  f <- vellumplot:::.safe_formula("y ~ splines::ns(x, 3)")
  expect_identical(f[[3]][[1]], quote(ns))
  expect_identical(environment(f), vellumplot:::.spec_formula_env())
})

test_that("a gam smooth from an untrusted spec fits with mgcv's smooths only", {
  skip_if_not_installed("jsonlite")
  skip_if_not_installed("mgcv")
  df <- data.frame(x = 1:40, y = sin((1:40) / 4) + (1:40) / 10)
  p <- vplot(df) |>
    mark_smooth(x = x, y = y, method = "gam", formula = y ~ s(x, bs = "cs"))
  p2 <- spec_from_json(spec_to_json(p))
  expect_no_warning(vellum::as_vellum_scene(p2))
  genv <- vellumplot:::.spec_gam_env()
  expect_true(exists("s", envir = genv, inherits = FALSE))
  expect_false(exists("gam", envir = genv))
})

test_that("text options passed on to a model come from a list per argument", {
  ok <- list(
    list(family = "poisson"),
    list(family = "symmetric", degree = 1),
    list(na.action = "na.omit"),
    list(method = "REML", select = TRUE),
    list(control = list(maxit = 10))
  )
  for (a in ok) {
    expect_no_error(vellumplot:::.check_safe_fun_args(a, "method.args"))
  }
  bad <- list(
    list(family = ".spec_sandbox"),
    list(family = "nlevels"),
    list(na.action = "casefold"),
    list(method = "zz_fn"),
    list(link = "log"),
    list("poisson")
  )
  for (a in bad) {
    expect_error(
      vellumplot:::.check_safe_fun_args(a, "method.args"),
      class = "vellumplot_unsafe_spec",
      info = deparse(a)
    )
  }
})

test_that("a function named by anything but a single allowed string is refused", {
  for (v in list(list("mean"), c("mean", "max"), 1, TRUE, list(fun = "mean"))) {
    layer <- list(
      mark = "point",
      stat = "summary",
      encoding = list(x = list(field = "cyl"), y = list(field = "mpg")),
      stat_params = list(fun = v)
    )
    expect_error(
      from_spec(unsafe_spec(layer)),
      class = "vellumplot_unsafe_spec",
      info = deparse(v)
    )
  }
})

test_that("a formula given as an object, or without `~`, is refused", {
  base <- list(
    mark = "smooth",
    stat = "smooth",
    encoding = list(x = list(field = "wt"), y = list(field = "mpg"))
  )
  for (f in list(
    list(formula = "y ~ x"),
    list(.formula = "y ~ x", extra = 1),
    "log(x)",
    list(.formula = "nlevels(x)")
  )) {
    layer <- base
    layer$stat_params <- list(method = "lm", formula = f)
    expect_error(
      from_spec(unsafe_spec(layer)),
      class = "vellumplot_unsafe_spec",
      info = deparse(f)
    )
  }
})

test_that("size arguments must be small literals", {
  check <- function(e, ...) {
    vellumplot:::.check_safe_expr(e, "x", columns = c("x", "y"), ...)
  }
  expect_no_error(check(quote(cut(x, 5))))
  expect_no_error(check(quote(cut(x, c(-Inf, 0, Inf)))))
  expect_no_error(check(quote(format(x, nsmall = 2))))
  expect_no_error(check(quote(y ~ ns(x, df = 3)), formula = TRUE))
  expect_no_error(check(quote(y ~ s(x, k = 10, bs = "cs")), formula = TRUE))
  expect_no_error(check(quote(y ~ te(x, y)), formula = TRUE))
  bad <- list(
    quote(cut(x, 1e5)),
    quote(cut(x, c(1e5))),
    quote(cut(x, max(x))),
    quote(cut(x, 2 * 1e4)),
    quote(format(x, width = 1e6))
  )
  for (e in bad) {
    expect_error(check(e), class = "vellumplot_unsafe_spec", info = deparse(e))
  }
  expect_error(
    check(quote(y ~ poly(x, 1e5)), formula = TRUE),
    class = "vellumplot_unsafe_spec"
  )
})

test_that("every position's settings pass the key check", {
  skip_if_not_installed("jsonlite")
  ns <- asNamespace("vellumplot")
  for (fn in grep(
    "^position_",
    getNamespaceExports("vellumplot"),
    value = TRUE
  )) {
    pos <- get(fn, ns)()
    # the names the position object stores, which the layer keeps in
    # `stat_params` and the serializer writes
    expect_true(
      all(
        setdiff(names(unclass(pos)), "type") %in% vellumplot:::.STAT_PARAM_KEYS
      ),
      info = fn
    )
    p <- suppressWarnings(
      vplot(mtcars) |>
        mark_point(x = factor(cyl), y = mpg, color = factor(am), position = pos)
    )
    expect_no_error(spec_from_json(spec_to_json(p)), message = fn)
  }
  dodged <- vplot(mtcars) |>
    mark_point(
      x = factor(cyl),
      y = mpg,
      color = factor(am),
      position = position_dodge2(width = 0.5, padding = 0.2, reverse = TRUE)
    )
  expect_no_error(spec_from_json(spec_to_json(dodged)))
})

test_that("every mark that serializes reads back under the untrusted default", {
  skip_if_not_installed("jsonlite")
  d <- mtcars
  d$cyl_f <- factor(d$cyl)
  d$name <- rownames(mtcars)
  # the end points `mark_edges()` maps by default
  d$xend <- d$wt + 1
  d$yend <- d$mpg + 1
  tries <- list(
    function(f) f(vplot(d), x = wt, y = mpg),
    function(f) f(vplot(d), x = mpg),
    function(f) f(vplot(d), x = cyl_f, y = mpg),
    function(f) f(vplot(d), x = wt, y = mpg, label = name),
    function(f) f(vplot(d), x = wt, y = mpg, xend = wt + 1, yend = mpg + 1),
    function(f) f(vplot(d), x = wt, ymin = mpg - 1, ymax = mpg + 1),
    function(f) f(vplot(d), x = wt, y = mpg, angle = 1, radius = 0.2)
  )
  plots <- list()
  ns <- asNamespace("vellumplot")
  for (m in sort(grep(
    "^mark_",
    getNamespaceExports("vellumplot"),
    value = TRUE
  ))) {
    f <- get(m, ns)
    for (t in tries) {
      p <- tryCatch(
        suppressWarnings(suppressMessages(t(f))),
        error = function(e) NULL
      )
      if (
        !is.null(p) && !is.null(tryCatch(as_spec(p), error = function(e) NULL))
      ) {
        plots[[m]] <- p
        break
      }
    }
  }
  flows <- data.frame(
    from = c("a", "a", "b"),
    to = c("b", "c", "c"),
    value = c(3, 2, 1)
  )
  tree <- data.frame(
    id = c("r", "a", "b"),
    parent = c(NA, "r", "r"),
    value = c(0, 2, 3)
  )
  plots$chord <- vplot(flows) |> mark_chord(from = from, to = to, value = value)
  plots$sankey <- vplot(flows) |>
    mark_sankey(from = from, to = to, value = value)
  plots$hierarchy <- vplot(tree) |>
    mark_hierarchy(id = id, parent = parent, value = value)
  plots$smooth_glm <- vplot(d) |>
    mark_smooth(
      x = wt,
      y = am,
      method = "glm",
      method.args = list(family = "binomial")
    )
  plots$window <- vplot(d) |>
    mark_line(x = wt, y = mpg, window = list(op = "mean", k = 3))
  plots$histogram <- vplot(d) |>
    mark_histogram(x = mpg, breaks = c(10, 20, 30, 40), closed = "left")
  plots$boxplot <- vplot(d) |> mark_boxplot(x = cyl_f, y = mpg, varwidth = TRUE)
  plots$label_border <- vplot(d) |>
    mark_label(
      x = wt,
      y = mpg,
      label = cyl_f,
      border_color = "red",
      text_color = "navy",
      label_padding = 1,
      label_radius = 0
    )
  expect_gt(length(plots), 60L)
  for (nm in names(plots)) {
    expect_no_error(
      spec_from_json(spec_to_json(plots[[nm]])),
      class = "vellumplot_unsafe_spec",
      message = nm
    )
  }
})

test_that("settings that size a computation are capped", {
  pts <- list(x = list(field = "wt"), y = list(field = "mpg"))
  layers <- list(
    list(mark = "bar", stat = "bin", stat_params = list(bins = 1e9)),
    list(
      mark = "bar",
      stat = "bin",
      stat_params = list(bins = list(.integer = 1e9))
    ),
    list(mark = "fun", params = list(fun = "dnorm", n = 1e9)),
    list(mark = "area", stat = "density", stat_params = list(n = 1e9)),
    list(mark = "text", stat = "outlier", stat_params = list(k = 1e9)),
    list(
      mark = "bar",
      stat = "bin",
      stat_params = list(breaks = seq_len(20001))
    ),
    list(
      mark = "smooth",
      stat = "smooth",
      stat_params = list(
        method = "glm",
        method.args = list(control = list(maxit = 1e9))
      )
    ),
    list(mark = "fun", params = list(fun = "dnorm", args = list(sd = 1e9))),
    list(
      mark = "edge_bundle",
      stat_params = list(params = list(iterations = 1e9))
    ),
    list(mark = "edge_bundle", stat_params = list(params = list(fun = "zz_fn")))
  )
  for (layer in layers) {
    layer$encoding <- pts
    expect_error(
      from_spec(unsafe_spec(layer)),
      class = "vellumplot_unsafe_spec",
      info = deparse(c(layer$params, layer$stat_params))
    )
  }
})

test_that("an untrusted spec refuses a constant setting of the wrong type", {
  flows <- data.frame(
    from = c("a", "a", "b"),
    to = c("b", "c", "c"),
    value = c(3, 2, 1)
  )
  spec <- as_spec(
    vplot(flows) |> mark_chord(from = from, to = to, value = value)
  )
  refused <- function(params, field, words) {
    s <- spec
    s$layers[[1]]$params <- utils::modifyList(s$layers[[1]]$params, params)
    err <- expect_error(
      from_spec(s, trusted = FALSE),
      words,
      class = "vellumplot_unsafe_spec"
    )
    expect_identical(err$field, paste0("layers[[1]]$params$", field))
  }
  refused(list(gap = "wide"), "gap", "a single finite number")
  refused(list(gap = c(0.01, 0.02)), "gap", "a single finite number")
  refused(list(gap = list(a = 1)), "gap", "a single finite number")
  refused(list(sort = 3), "sort", "a single string")
  refused(list(label = list(a = 1)), "label", "`true`, `false`, numbers or")
  refused(list(gap = list(.formula = "~ 1")), "gap", "not a formula")
  # a hierarchy's flags and a label's box
  tree <- data.frame(
    id = c("r", "a", "b"),
    parent = c(NA, "r", "r"),
    value = c(0, 2, 3)
  )
  h <- as_spec(
    vplot(tree) |> mark_hierarchy(id = id, parent = parent, value = value)
  )
  h$layers[[1]]$params$show_values <- "yes"
  expect_error(
    from_spec(h, trusted = FALSE),
    "`true` or `false`",
    class = "vellumplot_unsafe_spec"
  )
  l <- as_spec(
    vplot(mtcars) |> mark_label(x = wt, y = mpg, label = "a")
  )
  l$layers[[1]]$params$label_radius <- "round"
  expect_error(
    from_spec(l, trusted = FALSE),
    "label_radius",
    class = "vellumplot_unsafe_spec"
  )
  l$layers[[1]]$params$label_radius <- NULL
  l$layers[[1]]$params$text_color <- 12
  err <- expect_error(
    from_spec(l, trusted = FALSE),
    "a single string",
    class = "vellumplot_unsafe_spec"
  )
  expect_identical(err$field, "layers[[1]]$params$text_color")
  # a number as a text label reads back untrusted
  for (p in list(
    vplot(mtcars) |> mark_text(x = wt, y = mpg, label = 5),
    vplot(mtcars) |> mark_label(x = wt, y = mpg, label = 3.5)
  )) {
    expect_no_error(vellum::as_vellum_scene(from_spec(
      as_spec(p),
      trusted = FALSE
    )))
    expect_no_error(spec_from_json(spec_to_json(p)))
  }
  # the right types read, and a trusted spec is not checked
  s <- spec
  s$layers[[1]]$params[c("gap", "sort", "label")] <- list(0.05, "value", FALSE)
  expect_no_error(from_spec(s, trusted = FALSE))
  s$layers[[1]]$params$gap <- "wide"
  expect_no_error(from_spec(s, trusted = TRUE))
})

test_that("a data column cannot set a size, and interaction() takes few variables", {
  spec <- unsafe_spec(list(
    encoding = list(x = list(expr = "cut(wt, mpg)"), y = list(field = "mpg"))
  ))
  expect_error(from_spec(spec), class = "vellumplot_unsafe_spec")
  check <- function(e, ...) {
    vellumplot:::.check_safe_expr(e, "x", columns = c("x", "y", "g"), ...)
  }
  expect_no_error(check(quote(interaction(x, y, g))))
  expect_error(
    check(quote(interaction(x, y, g, x, y))),
    class = "vellumplot_unsafe_spec"
  )
  expect_error(
    check(quote(y ~ s(x, by = g)), formula = TRUE),
    class = "vellumplot_unsafe_spec"
  )
  expect_no_error(check(quote(cut(x, c(0, 5e4, Inf)))))
})

test_that("interaction() in an untrusted spec does not build every combination of large inputs", {
  skip_if_not_installed("jsonlite")
  n <- 60
  d <- data.frame(
    a = seq_len(n),
    b = seq_len(n),
    c = seq_len(n),
    e = seq_len(n)
  )
  p <- vplot(d) |>
    mark_point(x = a, y = b, color = interaction(a, b, c, e)) |>
    guides(color = "none")
  # every combination would be 60^4 levels; only the 60 that occur are built
  levs <- eval(quote(interaction(a, b, c, e)), as.list(d), .spec_sandbox())
  expect_length(levels(levs), n)
  expect_no_error(vellum::as_vellum_scene(spec_from_json(spec_to_json(p))))

  # few combinations are all kept, so the untrusted plot draws as the plot
  # built in R does, also with a scale that shows unused levels
  for (q in list(
    vplot(mtcars) |>
      mark_point(x = wt, y = mpg, color = interaction(cyl, gear)),
    vplot(mtcars) |>
      mark_point(x = wt, y = mpg, color = interaction(cyl, gear)) |>
      scale_color_discrete(drop = FALSE)
  )) {
    json <- spec_to_json(q)
    expect_identical(plot_svg(spec_from_json(json)), plot_svg(q))
  }

  check <- function(e) {
    .check_safe_expr(e, "x", columns = c("x", "y"))
  }
  expect_error(
    check(quote(interaction(x, y, drop = FALSE))),
    "leave out `drop`",
    class = "vellumplot_unsafe_spec"
  )
})

test_that("a field must name a column of the data", {
  refused <- function(layer, where, msg) {
    err <- expect_error(
      from_spec(unsafe_spec(layer)),
      msg,
      class = "vellumplot_unsafe_spec"
    )
    expect_identical(err$field, where)
  }
  enc <- function(x) list(encoding = list(x = x, y = list(field = "mpg")))
  refused(
    enc(list(field = "")),
    "layers[[1]]$encoding$x$field",
    "must not be empty"
  )
  for (dots in c("...", "..1")) {
    refused(
      enc(list(field = dots)),
      "layers[[1]]$encoding$x$field",
      "cannot name a column"
    )
  }
  refused(
    enc(list(field = "nope")),
    "layers[[1]]$encoding$x$field",
    "`nope` is not a column"
  )
  ia <- function(rec) {
    c(enc(list(field = "wt")), list(interactivity = rec))
  }
  refused(
    ia(list(data_id = list(field = "nope"))),
    "layers[[1]]$interactivity$data_id$field",
    "`nope` is not a column"
  )
  refused(
    ia(list(tooltip = list(list(field = "wt"), list(field = "...")))),
    "layers[[1]]$interactivity$tooltip[[2]]$field",
    "cannot name a column"
  )
  # a stat variable is no data column, but a layer's input to its stat is
  expect_no_error(from_spec(unsafe_spec(enc(list(
    field = "count",
    after_stat = TRUE
  )))))
  err <- expect_error(
    from_spec(unsafe_spec(list(
      mark = "bar",
      stat = "bin",
      encoding = list(x = list(field = "nope"))
    ))),
    class = "vellumplot_unsafe_spec"
  )
  expect_identical(err$field, "layers[[1]]$encoding$x$field")
  # nor are the tidy evaluation pronouns
  for (pronoun in c(".data", ".env")) {
    refused(
      enc(list(field = pronoun)),
      "layers[[1]]$encoding$x$field",
      "cannot name a column"
    )
  }
  # a column the reader takes as a plain name passes
  ok <- from_spec(unsafe_spec(ia(list(tooltip = list(field = "cyl")))))
  expect_s3_class(ok@layers[[1]]@interactivity$tooltip, "quosure")
})

test_that("a layer must name a stat the compile knows", {
  spec <- unsafe_spec(list(
    mark = "bar",
    stat = "system",
    encoding = list(x = list(field = "wt"))
  ))
  err <- expect_error(from_spec(spec), class = "vellumplot_unsafe_spec")
  expect_identical(err$field, "layers[[1]]$stat")
  expect_error(from_spec(spec, trusted = TRUE), class = "vellumplot_bad_spec")
})

test_that("an empty facet variable is refused", {
  spec <- unsafe_spec(
    list(encoding = list(x = list(field = "wt"), y = list(field = "mpg"))),
    list(facet = list(type = "wrap", cols = list("")))
  )
  err <- expect_error(from_spec(spec), class = "vellumplot_unsafe_spec")
  expect_identical(err$field, "facet$cols[[1]]")
  expect_error(from_spec(spec, trusted = TRUE), class = "vellumplot_bad_spec")
})

test_that("an after_stat() field the stat does not compute is reported at build", {
  spec <- unsafe_spec(list(
    mark = "bar",
    stat = "bin",
    encoding = list(
      x = list(field = "wt"),
      y = list(field = "nope", after_stat = TRUE)
    )
  ))
  p <- from_spec(spec)
  expect_error(.build_panels(p), "count", class = "vellumplot_bad_spec")
  # one the stat computes builds
  spec$layers[[1]]$encoding$y$field <- "density"
  expect_no_error(.build_panels(from_spec(spec)))
})

test_that("an untrusted spec resolves a transform name only from scales", {
  canary <- withr::local_tempfile()
  withr::defer(rm("transform_evil", envir = globalenv()))
  assign(
    "transform_evil",
    function() {
      file.create(canary)
      scales::transform_identity()
    },
    envir = globalenv()
  )
  df <- data.frame(wt = c(1, 2, 3), mpg = c(10, 20, 30))
  spec <- as_spec(
    vplot(df) |>
      mark_point(x = wt, y = mpg) |>
      scale_y_continuous(transform = "log10")
  )
  # a scale's transform
  evil <- spec
  evil$scales[[1]]$trans <- "evil"
  expect_error(
    from_spec(evil, trusted = FALSE),
    "not a known transform",
    class = "vellumplot_unsafe_spec"
  )
  expect_false(file.exists(canary))
  # a coord_trans() transform
  ct <- as_spec(
    vplot(df) |> mark_point(x = wt, y = mpg) |> coord_trans(y = "sqrt")
  )
  ct$coord$ytrans <- "evil"
  expect_error(from_spec(ct, trusted = FALSE), class = "vellumplot_unsafe_spec")
  expect_false(file.exists(canary))
  # scales' own names, and vellumplot's, still read
  for (tn in c(
    "log10",
    "sqrt",
    "reverse",
    "log2",
    "reciprocal",
    "exp",
    "symlog"
  )) {
    ok <- spec
    ok$scales[[1]]$trans <- tn
    expect_no_error(from_spec(ok, trusted = FALSE))
  }
  # a trusted spec resolves the name as before
  expect_no_error(vellum::as_vellum_scene(from_spec(evil, trusted = TRUE)))
  expect_true(file.exists(canary))
})

test_that("an untrusted spec may list at most 1,000 scale breaks or labels", {
  df <- data.frame(wt = c(1, 2, 3), mpg = c(10, 20, 30))
  spec <- as_spec(
    vplot(df) |>
      mark_point(x = wt, y = mpg) |>
      scale_x_continuous(
        breaks = c(1, 2),
        sec.axis = sec_axis(~ . * 2, breaks = c(2, 4))
      )
  )
  many <- seq(0, 4, length.out = 1001)
  expect_cap <- function(s, field) {
    expect_error(
      from_spec(s, trusted = FALSE),
      "at most 1,000",
      class = "vellumplot_unsafe_spec"
    )
    err <- tryCatch(from_spec(s, trusted = FALSE), error = identity)
    expect_identical(err$field, field)
    # a trusted spec is read as it is
    expect_no_error(from_spec(s, trusted = TRUE))
  }
  s <- spec
  s$scales[[1]]$breaks <- many
  expect_cap(s, "scales[[1]]$breaks")
  s <- spec
  s$scales[[1]]$labels <- rep("a", 1001)
  expect_cap(s, "scales[[1]]$labels")
  s <- spec
  s$scales[[1]]$sec_axis$breaks <- many
  expect_cap(s, "scales[[1]]$sec_axis$breaks")
  s <- spec
  s$scales[[1]]$sec_axis$labels <- rep("a", 1001)
  expect_cap(s, "scales[[1]]$sec_axis$labels")
  # a date record counts the dates it holds
  dd <- data.frame(d = as.Date("2020-01-01") + 0:2, y = 1:3)
  ds <- as_spec(
    vplot(dd) |>
      mark_point(x = d, y = y) |>
      scale_x_date(breaks = as.Date("2020-01-02"))
  )
  dates <- as.character(as.Date("2020-01-01") + seq(0, 2, length.out = 1001))
  ds$scales[[1]]$breaks <- list(.Date = dates)
  expect_error(
    from_spec(ds, trusted = FALSE),
    "at most 1,000",
    class = "vellumplot_unsafe_spec"
  )
  # a key that only starts with `sec_axis` is not read as the secondary axis
  s <- spec
  s$scales[[1]]$sec_axis <- NULL
  s$scales[[1]]$sec_axis_x <- utils::modifyList(
    spec$scales[[1]]$sec_axis,
    list(breaks = many)
  )
  p <- from_spec(s, trusted = FALSE)
  expect_null(p@scales[[1]]@sec_axis)
  # up to the cap reads
  s <- spec
  s$scales[[1]]$breaks <- many[-1]
  expect_no_error(from_spec(s, trusted = FALSE))
})

# The field an untrusted read of `spec` refuses, failing if it reads.
refused_field <- function(spec, words = NULL) {
  err <- expect_error(
    from_spec(spec, trusted = FALSE),
    words,
    class = "vellumplot_unsafe_spec"
  )
  err$field
}

test_that("a hierarchy's inner radius must lie in [0, 1), from a spec too", {
  tree <- data.frame(
    id = c("r", "a", "b"),
    parent = c(NA, "r", "r"),
    value = c(0, 2, 3)
  )
  h <- as_spec(
    vplot(tree) |> mark_hierarchy(id = id, parent = parent, value = value)
  )
  for (r in list(7, -0.1, 1)) {
    h$layers[[1]]$params$inner_radius <- r
    expect_identical(
      refused_field(h, "inner_radius"),
      "layers[[1]]$params$inner_radius"
    )
    # a trusted spec is refused when the layout is built, not in the drawing
    expect_error(
      vellum::as_vellum_scene(from_spec(h, trusted = TRUE)),
      "must be a single number in"
    )
  }
  h$layers[[1]]$params$inner_radius <- 0.4
  expect_no_error(vellum::as_vellum_scene(from_spec(h, trusted = FALSE)))
  h$layers[[1]]$params$lighten <- 2
  expect_identical(refused_field(h, "lighten"), "layers[[1]]$params$lighten")
})

test_that("an untrusted nudge is one number or one per row of the data", {
  d <- data.frame(x = 1:4, y = 1:4)
  s <- as_spec(vplot(d) |> mark_text(x = x, y = y, label = "a", nudge_x = 1))
  s$layers[[1]]$params$nudge_x <- c(1, 2, 3)
  expect_identical(
    refused_field(s, "one per row of the data \\(4\\), not 3"),
    "layers[[1]]$params$nudge_x"
  )
  s$layers[[1]]$params$nudge_x <- c(1, 2, 3, 4)
  expect_no_error(vellum::as_vellum_scene(from_spec(s, trusted = FALSE)))
  # a position's nudge is one number
  p <- as_spec(
    vplot(d) |> mark_point(x = x, y = y, position = position_nudge(x = 1))
  )
  p$layers[[1]]$stat_params$nudge_y <- c(1, 2)
  expect_identical(refused_field(p), "layers[[1]]$stat_params$nudge_y")
})

test_that("an untrusted spec refuses an aesthetic constant of the wrong type", {
  s <- unsafe_spec(list(
    encoding = list(x = list(field = "wt"), y = list(field = "mpg"))
  ))
  bad <- list(
    size = "big",
    alpha = "half",
    color = TRUE,
    fill = list(a = 1),
    linewidth = TRUE,
    shape = list(1, 2),
    angle = "steep"
  )
  for (nm in names(bad)) {
    t <- s
    t$layers[[1]]$params <- stats::setNames(list(bad[[nm]]), nm)
    expect_identical(
      refused_field(t),
      paste0("layers[[1]]$params$", nm),
      info = nm
    )
  }
  # the right types, a missing value among them, read
  s$layers[[1]]$params <- list(
    size = 3,
    alpha = NA,
    color = "red",
    fill = NA,
    shape = "circle",
    linetype = 2
  )
  expect_no_error(vellum::as_vellum_scene(from_spec(s, trusted = FALSE)))
  # a colour may be a palette number, as in a trusted plot
  p <- vplot(mtcars) |> mark_point(x = wt, y = mpg, color = 2)
  expect_no_error(vellum::as_vellum_scene(spec_from_json(spec_to_json(p))))
})

test_that("a text setting must be one its constructor allows", {
  flows <- data.frame(
    from = c("a", "a", "b"),
    to = c("b", "c", "c"),
    value = c(3, 2, 1)
  )
  ch <- as_spec(
    vplot(flows) |> mark_chord(from = from, to = to, value = value)
  )
  for (bad in list(
    list(sort = "evil"),
    list(direction = "sideways"),
    list(link_color = "both")
  )) {
    s <- ch
    s$layers[[1]]$params <- utils::modifyList(s$layers[[1]]$params, bad)
    expect_identical(
      refused_field(s, "must be one of"),
      paste0("layers[[1]]$params$", names(bad))
    )
  }
  tree <- data.frame(
    id = c("r", "a", "b"),
    parent = c(NA, "r", "r"),
    value = c(0, 2, 3)
  )
  h <- as_spec(
    vplot(tree) |> mark_hierarchy(id = id, parent = parent, value = value)
  )
  h$layers[[1]]$params$type <- "pyramid"
  expect_identical(refused_field(h), "layers[[1]]$params$type")
  # a stat's rule is checked the same way
  hist <- as_spec(vplot(mtcars) |> mark_histogram(x = mpg, bins = 10))
  hist$layers[[1]]$stat_params$closed <- "evil"
  expect_identical(
    refused_field(hist, "\"right\", \"left\""),
    "layers[[1]]$stat_params$closed"
  )
  # a justification is a word vellum knows or a number, as text too
  tx <- as_spec(vplot(mtcars) |> mark_text(x = wt, y = mpg, label = "a"))
  tx$layers[[1]]$params$vjust <- "evil"
  expect_identical(
    refused_field(tx, "\"bottom\", \"centre\""),
    "layers[[1]]$params$vjust"
  )
  tx$layers[[1]]$params$vjust <- "top"
  tx$layers[[1]]$params$hjust <- "0.25"
  expect_no_error(vellum::as_vellum_scene(from_spec(tx, trusted = FALSE)))
  v <- as_spec(vplot(mtcars) |> mark_violin(x = factor(cyl), y = mpg))
  v$layers[[1]]$stat_params$bw <- "widest"
  expect_identical(refused_field(v), "layers[[1]]$stat_params$bw")
  v$layers[[1]]$stat_params$bw <- 0.5
  expect_no_error(from_spec(v, trusted = FALSE))
})

test_that("an untrusted spec refuses a stat setting of the wrong type", {
  sm <- as_spec(vplot(mtcars) |> mark_smooth(x = wt, y = mpg, method = "lm"))
  bad <- list(se = "yes", level = "high", span = list(a = 1))
  for (nm in names(bad)) {
    s <- sm
    s$layers[[1]]$stat_params[[nm]] <- bad[[nm]]
    expect_identical(
      refused_field(s),
      paste0("layers[[1]]$stat_params$", nm),
      info = nm
    )
  }
  d <- as_spec(vplot(mtcars) |> mark_density(x = mpg))
  d$layers[[1]]$stat_params$adjust <- "more"
  expect_identical(refused_field(d), "layers[[1]]$stat_params$adjust")
})

test_that("an untrusted spec types its scale fields and checks a date interval", {
  dd <- data.frame(d = as.Date("2020-01-01") + 0:30, y = 1:31)
  s <- as_spec(
    vplot(dd) |>
      mark_point(x = d, y = y) |>
      scale_x_date(date_labels = "%b", date_breaks = "1 week")
  )
  t <- s
  t$scales[[1]]$date_labels <- 5
  expect_identical(
    refused_field(t, "a single string"),
    "scales[[1]]$date_labels"
  )
  t <- s
  t$scales[[1]]$date_breaks <- "1 fortnight"
  err <- tryCatch(from_spec(t, trusted = FALSE), error = identity)
  expect_s3_class(err, "vellumplot_unsafe_spec")
  expect_identical(err$field, "scales[[1]]$date_breaks")
  expect_match(conditionMessage(err), "1 fortnight", fixed = TRUE)
  t <- s
  t$scales[[1]]$date_minor_breaks <- "often"
  expect_identical(refused_field(t), "scales[[1]]$date_minor_breaks")
  c <- as_spec(
    vplot(mtcars) |>
      mark_point(x = wt, y = mpg) |>
      scale_y_continuous(oob = "squish", expand = c(0, 1))
  )
  t <- c
  t$scales[[1]]$oob <- "explode"
  expect_identical(refused_field(t, "must be one of"), "scales[[1]]$oob")
  t <- c
  t$scales[[1]]$expand <- "wide"
  expect_identical(refused_field(t), "scales[[1]]$expand")
  expect_no_error(from_spec(c, trusted = FALSE))
  expect_no_error(from_spec(s, trusted = FALSE))
})

test_that("an untrusted Vega-Lite axis lists at most 1,000 values of its field's type", {
  vl <- function(values, type = "quantitative", guide = "axis") {
    x <- list(field = "a", type = type)
    x[[guide]] <- list(values = values)
    jsonlite::toJSON(
      list(
        data = list(values = list(list(a = 1, b = 2), list(a = 2, b = 3))),
        mark = "point",
        encoding = list(x = x, y = list(field = "b", type = "quantitative"))
      ),
      auto_unbox = TRUE
    )
  }
  refused <- function(json, words) {
    err <- expect_error(
      spec_from_vegalite(json),
      words,
      class = "vellumplot_unsafe_spec"
    )
    expect_identical(err$field, "encoding$x$axis$values")
  }
  refused(vl(list("a", "b")), "quantitative field must be numbers")
  refused(vl(list(TRUE, FALSE)), "must be numbers")
  refused(vl(list(list(a = 1))), "must be numbers")
  refused(vl(as.list(seq(0, 3, length.out = 1001))), "at most 1,000 values")
  refused(vl(as.list(rep("x", 1001)), "nominal"), "at most 1,000 values")
  refused(vl(list(list(1, 2)), "nominal"), "numbers, strings or booleans")
  # a layer's encoding is checked too
  lay <- jsonlite::fromJSON(vl(list(1, 2)), simplifyVector = FALSE)
  lay$layer <- list(list(mark = "point", encoding = lay$encoding))
  lay$layer[[1]]$encoding$x$axis$values <- list("a")
  lay$encoding <- NULL
  lay$mark <- NULL
  err <- expect_error(
    spec_from_vegalite(jsonlite::toJSON(lay, auto_unbox = TRUE)),
    class = "vellumplot_unsafe_spec"
  )
  expect_identical(err$field, "layer[[1]]$encoding$x$axis$values")
  # values of the field's type read, and a trusted spec is not checked
  expect_no_error(spec_from_vegalite(vl(list(1, 2))))
  expect_no_warning(
    vellum::as_vellum_scene(spec_from_vegalite(vl(list("1", "2.5"))))
  )
  expect_no_error(spec_from_vegalite(vl(list("2020-01-01"), "temporal")))
  expect_no_error(
    spec_from_vegalite(vl(list(list(year = 2020, month = 1)), "temporal"))
  )
  expect_no_error(
    suppressWarnings(spec_from_vegalite(vl(list("a")), trusted = TRUE))
  )
})
