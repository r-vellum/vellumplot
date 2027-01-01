# Feature 1: LLM / agent tooling (spec_fields, spec_diagnose, vplot_from_spec,
# vplot_ask, and the MCP dispatch core).

test_that("spec_fields infers encoding types", {
  df <- data.frame(
    q = 1:3,
    n = c("a", "b", "c"),
    o = ordered(c("lo", "hi", "lo"), levels = c("lo", "hi")),
    t = as.Date("2020-01-01") + 0:2
  )
  f <- spec_fields(df)
  expect_identical(f$type[f$name == "q"], "quantitative")
  expect_identical(f$type[f$name == "n"], "nominal")
  expect_identical(f$type[f$name == "o"], "ordinal")
  expect_identical(f$type[f$name == "t"], "temporal")
})

test_that("spec_diagnose accepts a valid spec", {
  spec <- as_spec(vplot(mtcars) |> mark_point(x = wt, y = mpg))
  d <- spec_diagnose(spec, data = mtcars)
  expect_true(d$ok)
  expect_s7_class(d$plot, PlotSpec)
  expect_length(d$diagnostics, 0)
})

test_that("spec_diagnose flags an unknown field with a suggestion, no throw", {
  spec <- as_spec(vplot(mtcars) |> mark_point(x = wt, y = mpg))
  # corrupt a field name to a near-miss of a real column
  spec$layers[[1]]$encoding$x$field <- "wtt"
  d <- spec_diagnose(spec, data = mtcars)
  expect_false(d$ok)
  errs <- Filter(function(x) x$severity == "error", d$diagnostics)
  expect_true(any(vapply(
    errs,
    function(e) identical(e$field, "wtt"),
    logical(1)
  )))
  expect_true(any(grepl("wt", vapply(errs, function(e) e$hint, character(1)))))
})

test_that("spec_diagnose warns about a selection used but declared nowhere", {
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, color = condition("brushh", cyl, "grey")) |>
    select_interval("brush")
  d <- spec_diagnose(p)
  # the static plot still draws, so the verdict stays ok
  expect_true(d$ok)
  warns <- Filter(function(x) x$severity == "warning", d$diagnostics)
  msgs <- vapply(warns, function(x) x$message, character(1))
  hit <- grepl("'brushh'", msgs, fixed = TRUE)
  expect_equal(sum(hit), 1L)
  expect_match(msgs[hit], "condition() on color", fixed = TRUE)
  expect_match(warns[hit][[1]]$hint, "Did you mean: brush?", fixed = TRUE)

  d2 <- spec_diagnose(
    vplot(mtcars) |> mark_point(x = wt, y = mpg) |> filter_by("nothing")
  )
  msgs2 <- vapply(d2$diagnostics, function(x) x$message, character(1))
  expect_true(any(grepl(
    "'nothing' is used by filter_by()",
    msgs2,
    fixed = TRUE
  )))

  # a declared selection is not reported
  ok <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, color = condition("brush", cyl, "grey")) |>
    select_interval("brush")
  expect_length(spec_diagnose(ok)$diagnostics, 0L)
})

test_that("vplot_from_spec returns a plot or throws classed error", {
  good <- as_spec(vplot(mtcars) |> mark_point(x = wt, y = mpg))
  expect_s7_class(vplot_from_spec(good, data = mtcars), PlotSpec)

  bad <- good
  bad$layers[[1]]$encoding$y$field <- "nope"
  expect_error(
    vplot_from_spec(bad, data = mtcars),
    class = "vellumplot_spec_invalid"
  )
})

test_that("vplot_from_spec parses a JSON string", {
  skip_if_not_installed("jsonlite")
  json <- spec_to_json(vplot(mtcars) |> mark_point(x = wt, y = mpg))
  expect_s7_class(vplot_from_spec(json), PlotSpec)
})

test_that("vplot_from_spec() and vplot_ask() print braces in spec text instead of evaluating them", {
  skip_if_not_installed("jsonlite")
  flag <- tempfile()
  withr::defer(unlink(flag))
  payload <- sprintf("{file.create('%s')}", gsub("\\\\", "/", flag))
  spec <- as_spec(vplot(mtcars) |> mark_point(x = wt, y = mpg))
  spec$layers[[1]]$encoding$x$field <- payload
  json <- jsonlite::toJSON(spec, auto_unbox = TRUE, null = "null")

  err <- expect_error(
    vplot_from_spec(json, data = mtcars),
    class = "vellumplot_spec_invalid"
  )
  expect_false(file.exists(flag))
  expect_match(conditionMessage(err), payload, fixed = TRUE)

  expect_error(
    vplot_ask("x", mtcars, function(payload) json),
    class = "vellumplot_spec_invalid"
  )
  expect_false(file.exists(flag))
})

test_that("vplot_ask runs the grounding + validate loop with a stub responder", {
  skip_if_not_installed("jsonlite")
  responder <- function(payload) {
    expect_true("wt" %in% payload$fields$name)
    expect_true(grepl("layers", payload$schema))
    spec_to_json(vplot(mtcars) |> mark_point(x = wt, y = mpg))
  }
  p <- vplot_ask("scatter of wt vs mpg", mtcars, responder)
  expect_s7_class(p, PlotSpec)
})

test_that("MCP dispatch handles initialize, tools/list, and notifications", {
  skip_if_not_installed("jsonlite")
  init <- .mcp_dispatch(list(jsonrpc = "2.0", id = 1, method = "initialize"))
  expect_identical(init$result$serverInfo$name, "vellumplot")

  tools <- .mcp_dispatch(list(jsonrpc = "2.0", id = 2, method = "tools/list"))
  names <- vapply(tools$result$tools, function(t) t$name, character(1))
  expect_setequal(names, c("get_schema", "list_fields", "render_spec"))

  # a notification (no id) yields no response
  expect_null(.mcp_dispatch(list(
    jsonrpc = "2.0",
    method = "notifications/initialized"
  )))
})

test_that("MCP render_spec returns diagnostics on a bad spec", {
  skip_if_not_installed("jsonlite")
  csv <- tempfile(fileext = ".csv")
  utils::write.csv(mtcars, csv, row.names = FALSE)
  spec <- as_spec(vplot(mtcars) |> mark_point(x = wt, y = mpg))
  spec$layers[[1]]$encoding$x$field <- "nope" # a hallucinated column
  bad <- jsonlite::toJSON(spec, auto_unbox = TRUE, null = "null")
  resp <- .mcp_dispatch(
    list(
      jsonrpc = "2.0",
      id = 3,
      method = "tools/call",
      params = list(
        name = "render_spec",
        arguments = list(spec = bad, data_path = basename(csv))
      )
    ),
    ctx = .mcp_context(data_dir = dirname(csv))
  )
  expect_true(resp$result$isError)
  expect_match(resp$result$content[[1]]$text, "Unknown field")
})

test_that("MCP render_spec renders a valid spec to a file", {
  skip_if_not_installed("jsonlite")
  out <- tempfile(fileext = ".svg")
  spec <- spec_to_json(vplot(mtcars) |> mark_point(x = wt, y = mpg))
  resp <- .mcp_dispatch(list(
    jsonrpc = "2.0",
    id = 4,
    method = "tools/call",
    params = list(
      name = "render_spec",
      arguments = list(spec = spec, out_path = out)
    )
  ))
  expect_false(isTRUE(resp$result$isError))
  expect_true(file.exists(out))
})

test_that("from_spec() uses supplied data when the spec has no data block", {
  spec <- as_spec(vplot(mtcars) |> mark_point(x = wt, y = mpg))
  spec$data <- NULL # encoding-only spec
  # supplied data wins -> compiles
  expect_no_error(vellum::as_vellum_scene(from_spec(spec, data = mtcars)))
  # no data anywhere -> a diagnostic naming the missing references, not a cryptic
  # low-level compile error
  expect_error(from_spec(spec), "references data field.*wt.*mpg|no data")
})

# -- compile report + pre-compile checks (spec_diagnose) ---------------------

diag_msgs <- function(d, severity) {
  hits <- Filter(function(x) identical(x$severity, severity), d$diagnostics)
  vapply(hits, function(x) x$message, character(1))
}

test_that("spec_diagnose accepts a PlotSpec and reports a clean plot", {
  d <- spec_diagnose(vplot(mtcars) |> mark_point(x = wt, y = mpg))
  expect_s3_class(d, "vellumplot_diagnosis")
  expect_true(d$ok)
  expect_s7_class(d$plot, PlotSpec)
  expect_length(d$diagnostics, 0)
  expect_identical(d$report$rows, 32L)
  expect_identical(d$report$dropped, 0L)
})

test_that("the report counts rows not shown per layer, and why", {
  df <- data.frame(
    x = c(1, 2, 3, NA, 5, 6),
    y = c(-1, 1, 10, 4, 100, 5)
  )
  p <- vplot(df) |>
    mark_point(x = x, y = y) |>
    scale_y_continuous(transform = "log10", limits = c(1, 50), oob = "keep") |>
    mark_line(x = x, y = x)
  d <- suppressWarnings(spec_diagnose(p))
  expect_true(d$ok) # rows not shown are a warning, not a failure
  r <- d$report
  expect_identical(r$layer, 1:2)
  expect_identical(r$mark, c("point", "line"))
  # layer 1: row 4 has no x; row 1 is <= 0 on the log axis -- each row
  # counted once, under its first reason. Row 5 is above the limits but
  # `oob = "keep"` keeps it (drawn, clipped by the panel): `oob`, not dropped;
  # the default censors it
  expect_identical(r$missing, c(1L, 1L))
  expect_identical(r$transform, c(1L, 0L))
  expect_identical(r$limits, c(0L, 0L))
  expect_identical(r$dropped, c(2L, 1L))
  expect_identical(r$oob, c(1L, 0L))
  w <- diag_msgs(d, "warning")
  expect_length(w, 3L)
  expect_match(w[1], "Layer 1 (point): 1 of 6 rows", fixed = TRUE)
  expect_match(w[1], "clipped by the panel", fixed = TRUE)
  expect_match(w[2], "Layer 1 (point): 2 of 6 rows", fixed = TRUE)
  dflt <- suppressWarnings(spec_diagnose(
    vplot(df) |>
      mark_point(x = x, y = y) |>
      scale_y_continuous(transform = "log10", limits = c(1, 50))
  ))$report
  expect_identical(c(dflt$limits, dflt$dropped, dflt$oob), c(1L, 3L, 0L))
})

test_that("partial limits bound only the end they name; coord limits zoom", {
  df <- data.frame(x = c(-5, 1, 2, 30), y = 1:4)
  part <- spec_diagnose(
    vplot(df) |>
      mark_point(x = x, y = y) |>
      scale_x_continuous(limits = c(0, NA), oob = "keep")
  )
  expect_identical(part$report$oob, 1L)
  # xlim() censors by default
  part <- spec_diagnose(vplot(df) |> mark_point(x = x, y = y) |> xlim(0, NA))
  expect_identical(part$report$limits, 1L)
  part <- spec_diagnose(
    vplot(df) |>
      mark_point(x = x, y = y) |>
      scale_x_continuous(limits = c(0, NA), oob = "censor")
  )
  expect_identical(part$report$limits, 1L)
  zoom <- spec_diagnose(
    vplot(df) |> mark_point(x = x, y = y) |> coord_cartesian(xlim = c(0, 3))
  )
  expect_identical(zoom$report$dropped, 0L)
})

test_that("a missing facet or discrete position value is drawn, so not counted", {
  df <- data.frame(x = 1:4, y = 1:4, g = c("a", "b", NA, "a"))
  d <- spec_diagnose(vplot(df) |> mark_point(x = x, y = y) |> facet_wrap(~g))
  expect_identical(d$report$dropped, 0L)
  expect_false("facet" %in% names(d$report))
  d2 <- spec_diagnose(vplot(df) |> mark_point(x = g, y = y))
  expect_identical(d2$report$missing, 0L)
})

test_that("a missing non-position value is drawn, so it is not counted", {
  df <- data.frame(x = 1:3, y = 1:3, g = c("a", NA, "b"))
  d <- spec_diagnose(vplot(df) |> mark_point(x = x, y = y, color = g))
  expect_identical(d$report$dropped, 0L)
})

test_that("the report counts rows a stat leaves out itself", {
  # an infinite x is binned by no histogram bar
  df <- data.frame(x = c(1, 2, 3, Inf, NA, 6))
  d <- suppressWarnings(spec_diagnose(vplot(df) |> mark_histogram(x = x)))
  expect_identical(d$report$missing, 1L) # the NA, counted once, as missing
  expect_identical(d$report$stat, 1L)
  expect_identical(d$report$dropped, 2L)
  # consistent with the compile: the bars count exactly the rows not dropped
  b <- suppressWarnings(.build_panels(vplot(df) |> mark_histogram(x = x)))
  expect_identical(
    sum(b$panels[[1]]$resolved[[1]]$values$y),
    as.numeric(d$report$rows - d$report$dropped)
  )

  # a group too small for a density loses all its rows; an Inf in a kept group
  # loses just that row
  df2 <- data.frame(
    x = c(1, 2, 3, Inf, 5, 6, 7),
    g = c("a", "a", "a", "a", "b", "c", "c")
  )
  d2 <- suppressWarnings(spec_diagnose(
    vplot(df2) |> mark_density(x = x, color = g)
  ))
  expect_true(d2$ok)
  expect_identical(d2$report$stat, 2L) # the Inf in "a", the lone "b"
  w <- diag_msgs(d2, "warning")
  expect_match(
    w,
    "2 left out by the layer's statistic",
    fixed = TRUE,
    all = FALSE
  )
})

test_that("stat drops are mapped back to source rows across facet panels", {
  df <- data.frame(
    x = c(1, 2, Inf, 4, 5, 6, NA, 8),
    y = c(1, 3, 2, 4, 6, 5, 7, Inf),
    f = rep(c("p", "q"), each = 4)
  )
  p <- vplot(df) |>
    mark_smooth(x = x, y = y, method = "lm", formula = y ~ x) |>
    facet_wrap(~f)
  d <- suppressWarnings(spec_diagnose(p))
  # row 7 (NA x) is removed before the stat; rows 3 and 8 are infinite
  expect_identical(d$report$missing, 1L)
  expect_identical(d$report$stat, 2L)
  expect_identical(.stat_dropped_rows(p)[[1]], c(3L, 8L))
  # a panel whose stat drops the whole layer loses every one of its rows
  df2 <- data.frame(x = c(1, 2, 3, 4, 10), f = c("p", "p", "p", "p", "q"))
  d2 <- suppressWarnings(spec_diagnose(
    vplot(df2) |> mark_density(x = x) |> facet_wrap(~f)
  ))
  expect_true(d2$ok)
  expect_identical(d2$report$stat, 1L)
})

test_that("values outside colour / size limits are counted as oob, not dropped", {
  df <- data.frame(x = 1:6, y = 1:6, v = c(0, 50, 100, 150, 200, 300))
  p <- vplot(df) |>
    mark_point(x = x, y = y, color = v) |>
    scale_color_continuous(limits = c(50, 250))
  d <- spec_diagnose(p)
  expect_true(d$ok)
  expect_identical(d$report$oob, 2L)
  expect_identical(d$report$dropped, 0L)
  w <- diag_msgs(d, "warning")
  expect_length(w, 1L)
  expect_match(
    w,
    "2 of 6 rows have a value outside a scale's limits",
    fixed = TRUE
  )

  # a kept size is drawn extrapolated: oob; the default censors it: limits
  s <- spec_diagnose(
    vplot(df) |>
      mark_point(x = x, y = y, size = v) |>
      scale_size(limits = c(0, 100), oob = "keep")
  )
  expect_identical(s$report$oob, 3L)
  s <- suppressWarnings(spec_diagnose(
    vplot(df) |>
      mark_point(x = x, y = y, size = v) |>
      scale_size(limits = c(0, 100))
  ))
  expect_identical(c(s$report$limits, s$report$oob), c(3L, 0L))
  # a row already not shown is not counted again as oob
  df$y[6] <- NA
  m <- suppressWarnings(spec_diagnose(
    vplot(df) |>
      mark_point(x = x, y = y, size = v) |>
      scale_size(limits = c(0, 100), oob = "keep")
  ))
  expect_identical(m$report$missing, 1L)
  expect_identical(m$report$oob, 2L)
})

test_that("limits counts follow each scale's oob handler", {
  df <- data.frame(x = 1:6, y = 1:6, v = c(0, 50, 100, 150, 200, 300))
  rep_for <- function(p) suppressWarnings(spec_diagnose(p))$report
  # a position: censored (the default) -> not shown; kept (drawn and
  # clipped by the panel) or squished -> drawn
  keep <- rep_for(
    vplot(df) |>
      mark_point(x = v, y = y) |>
      scale_x_continuous(limits = c(50, 250), oob = "keep")
  )
  expect_identical(c(keep$limits, keep$oob), c(0L, 2L))
  dflt <- rep_for(
    vplot(df) |>
      mark_point(x = v, y = y) |>
      scale_x_continuous(limits = c(50, 250))
  )
  expect_identical(c(dflt$limits, dflt$oob), c(2L, 0L))
  cen <- rep_for(
    vplot(df) |>
      mark_point(x = v, y = y) |>
      scale_x_continuous(limits = c(50, 250), oob = "censor")
  )
  expect_identical(c(cen$limits, cen$oob), c(2L, 0L))
  sq <- rep_for(
    vplot(df) |>
      mark_point(x = v, y = y) |>
      scale_x_continuous(limits = c(50, 250), oob = "squish")
  )
  expect_identical(c(sq$limits, sq$dropped, sq$oob), c(0L, 0L, 2L))
  # a censored size draws no mark; a censored colour takes the NA colour
  sz <- rep_for(
    vplot(df) |>
      mark_point(x = x, y = y, size = v) |>
      scale_size(limits = c(50, 250), oob = "censor")
  )
  expect_identical(c(sz$limits, sz$oob), c(2L, 0L))
  col <- rep_for(
    vplot(df) |>
      mark_point(x = x, y = y, color = v) |>
      scale_color_continuous(limits = c(50, 250), oob = "censor")
  )
  expect_identical(c(col$dropped, col$oob), c(0L, 2L))
})

test_that("the report counts the rows a limits function removes, as the compile warns", {
  removed <- function(p) {
    n <- 0L
    withCallingHandlers(
      vellum::as_vellum_scene(p),
      vellumplot_missing_rows = function(c) {
        n <<- n + c$n_rows
        invokeRestart("muffleWarning")
      }
    )
    n
  }
  d <- data.frame(g = c("a", "b", "c", "d"), y = 1:4)
  plots <- list(
    discrete = vplot(d) |>
      mark_bar(x = g, y = y, stat = "identity") |>
      scale_x_discrete(limits = function(x) x[1:2]),
    continuous = vplot(mtcars) |>
      mark_point(x = wt, y = mpg) |>
      scale_x_continuous(limits = function(r) c(2, 4)),
    binned = vplot(mtcars) |>
      mark_histogram(x = wt, bins = 10) |>
      scale_x_continuous(limits = function(r) c(2, 4)),
    free = vplot(mtcars) |>
      mark_point(x = wt, y = mpg) |>
      facet_wrap(~cyl, scales = "free_x") |>
      scale_x_continuous(limits = function(r) c(r[1] + 0.5, r[2]))
  )
  expected <- c(discrete = 2L, continuous = 8L, binned = 8L, free = 25L)
  for (nm in names(plots)) {
    rep <- suppressWarnings(spec_diagnose(plots[[nm]]))$report
    expect_identical(rep$limits, expected[[nm]], label = nm)
    expect_identical(rep$dropped, removed(plots[[nm]]), label = nm)
  }
})

test_that("a facet variable missing from a layer's data is caught", {
  ann <- data.frame(x = 3, y = 30)
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg) |>
    mark_text(data = ann, x = x, y = y, label = "note") |>
    facet_wrap(~cyl)
  d <- spec_diagnose(p)
  expect_true(d$ok) # legal (annotation in every panel), but flagged
  w <- diag_msgs(d, "warning")
  expect_length(w, 1L)
  expect_match(w, "Layer 2's data has no facet variable 'cyl'", fixed = TRUE)

  # from the plot data itself it is an error, caught before compiling
  bad <- spec_diagnose(
    vplot(mtcars) |> mark_point(x = wt, y = mpg) |> facet_wrap(~nope)
  )
  expect_false(bad$ok)
  e <- diag_msgs(bad, "error")
  expect_length(e, 1L)
  expect_match(e, "Facet variable 'nope'", fixed = TRUE)
})

test_that("an unknown facet field in a spec is reported once", {
  spec <- as_spec(
    vplot(mtcars) |> mark_point(x = wt, y = mpg) |> facet_wrap(~cyl)
  )
  spec$facet$cols[[1]] <- "cyll"
  d <- spec_diagnose(spec, data = mtcars)
  expect_false(d$ok)
  fields <- vapply(d$diagnostics, function(x) x$field, character(1))
  expect_identical(sum(fields == "cyll", na.rm = TRUE), 1L)
})

test_that("one colour channel of different types across layers is caught", {
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, color = factor(cyl)) |>
    mark_point(x = wt, y = qsec, color = hp)
  d <- spec_diagnose(p)
  expect_false(d$ok)
  e <- diag_msgs(d, "error")
  # one specific finding, not a second generic "Compile failed" for the same
  expect_length(e, 1L)
  expect_match(e, "layer 2 maps color to a continuous variable", fixed = TRUE)
  expect_match(e, "layer 1 maps it to a nominal one", fixed = TRUE)

  # with the scale kind set explicitly the compile decides; the clash itself is
  # demoted to a warning (here a discrete scale, so `hp` becomes categories)
  ex <- spec_diagnose(p |> scale_color_discrete())
  expect_true(ex$ok)
  w <- diag_msgs(ex, "warning")
  expect_true(any(grepl("share one color scale", w, fixed = TRUE)))

  # color and fill are separate scales: their types may differ
  ok <- spec_diagnose(
    vplot(mtcars) |>
      mark_point(x = wt, y = mpg, color = factor(cyl)) |>
      mark_bar(x = wt, y = mpg, fill = hp)
  )
  expect_length(diag_msgs(ok, "error"), 0L)
})

test_that("a manual palette on a continuous channel is caught", {
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, color = hp) |>
    scale_color_manual(values = c("red", "blue"))
  d <- spec_diagnose(p)
  # the compile refuses it, as ggplot2 does, so the pre-compile check
  # reports it as an error and the dry-run compile is skipped
  expect_false(d$ok)
  e <- diag_msgs(d, "error")
  expect_length(e, 1L)
  expect_match(
    e,
    "manual/discrete palette is set on the color scale",
    fixed = TRUE
  )
  expect_length(diag_msgs(d, "warning"), 0L)
  # and the compile agrees
  expect_error(
    vellum::as_vellum_scene(p),
    "Continuous values supplied to a discrete"
  )
  # a manual palette on a discrete channel is what it is for
  ok <- spec_diagnose(
    vplot(mtcars) |>
      mark_point(x = wt, y = mpg, color = factor(am)) |>
      scale_color_manual(values = c("red", "blue"))
  )
  expect_length(ok$diagnostics, 0L)
})

test_that("a diagnosis prints a summary", {
  df <- data.frame(x = c(1, NA, 3), y = 1:3)
  d <- spec_diagnose(vplot(df) |> mark_point(x = x, y = y))
  out <- capture.output(print(d))
  expect_match(out[1], "<vellumplot diagnosis> ok: 0 errors, 1 warning")
  expect_true(any(grepl(
    "1 missing a position or size value",
    out,
    fixed = TRUE
  )))
  expect_true(any(grepl("Rows not shown, per layer", out, fixed = TRUE)))
})

test_that("the report counts the rows a missing or censored size drops, as the warning does", {
  removed <- function(p) {
    n <- 0L
    withCallingHandlers(
      vellum::as_vellum_scene(p),
      vellumplot_missing_rows = function(c) {
        n <<- n + c$n_rows
        invokeRestart("muffleWarning")
      }
    )
    n
  }
  df <- data.frame(
    x = 1:4,
    y = c(1, 3, 2, 4),
    s = c(1, NA, 3, 4),
    lab = letters[1:4]
  )
  marks <- list(
    point = vplot(df) |> mark_point(x = x, y = y, size = s),
    text = vplot(df) |> mark_text(x = x, y = y, label = lab, size = s),
    label = vplot(df) |> mark_label(x = x, y = y, label = lab, size = s),
    pointrange = vplot(df) |>
      mark_pointrange(x = x, y = y, ymin = y - 1, ymax = y + 1, size = s),
    constant = vplot(df) |> mark_point(x = x, y = y, size = NA)
  )
  for (nm in names(marks)) {
    d <- spec_diagnose(marks[[nm]])
    expect_identical(d$report$missing, removed(marks[[nm]]), info = nm)
    expect_identical(d$report$dropped, d$report$missing, info = nm)
  }
  expect_identical(spec_diagnose(marks$constant)$report$missing, 4L)
  d <- spec_diagnose(marks$point)
  expect_match(
    diag_msgs(d, "warning"),
    "1 of 4 rows will not be shown: 1 missing a position or size value.",
    fixed = TRUE
  )
  # A missing position and a missing size add up, as in the warning.
  both <- df
  both$x[1] <- NA
  p <- vplot(both) |> mark_point(x = x, y = y, size = s)
  expect_identical(spec_diagnose(p)$report$missing, 2L)
  expect_identical(removed(p), 2L)
  # A censored size is outside the limits, and not also counted as oob.
  cen <- spec_diagnose(
    vplot(df) |>
      mark_point(x = x, y = y, size = s) |>
      scale_size(limits = c(2, 5), oob = "censor")
  )$report
  expect_identical(c(cen$missing, cen$limits, cen$oob), c(1L, 1L, 0L))
  # An independent size scale per panel is the one the compile uses.
  df$f <- c("a", "a", "b", "b")
  ind <- vplot(df) |>
    mark_point(x = x, y = y, size = s) |>
    facet_wrap(~f) |>
    resolve_scale(size = "independent")
  expect_identical(spec_diagnose(ind)$report$missing, removed(ind))
})

test_that("graph and sf marks report their missing sizes too", {
  skip_if_not_installed("igraph")
  g <- igraph::make_ring(5)
  igraph::V(g)$w <- c(1, NA, 3, 4, 5)
  igraph::V(g)$name <- letters[1:5]
  igraph::E(g)$lab <- letters[1:5]
  igraph::E(g)$w <- c(1, NA, 3, 4, 5)
  base <- vgraph(g, layout = "circle") |> mark_edges()
  for (p in list(
    base |> mark_nodes(size = w),
    base |> mark_node_text(label = name, size = w),
    base |> mark_edge_text(label = lab, size = w)
  )) {
    expect_identical(spec_diagnose(p)$report$missing, c(0L, 1L))
  }
  skip_if_not_installed("sf")
  pts <- sf::st_sf(
    s = c(1, NA, 3),
    lab = c("a", "b", "c"),
    geometry = sf::st_sfc(
      sf::st_point(c(0, 0)),
      sf::st_point(c(1, 1)),
      sf::st_point(c(2, 0))
    )
  )
  expect_identical(
    spec_diagnose(vplot(pts) |> mark_sf(size = s))$report$missing,
    1L
  )
  expect_identical(
    spec_diagnose(
      vplot(pts) |> mark_sf_label(label = lab, size = s)
    )$report$missing,
    1L
  )
  d <- data.frame(
    x = 1:10,
    y = sin(1:10),
    g = rep(c("a", "b"), each = 5),
    s = rep(c(NA, 3), each = 5)
  )
  p <- vplot(d) |> mark_text_path(x = x, y = y, group = g, label = g, size = s)
  expect_identical(spec_diagnose(p)$report$missing, 5L)
})

test_that("a layer repeated in every panel counts its rows once, in the warning and the report", {
  removed <- function(p) {
    n <- 0L
    withCallingHandlers(
      vellum::as_vellum_scene(p),
      vellumplot_missing_rows = function(c) {
        n <<- n + c$n_rows
        invokeRestart("muffleWarning")
      }
    )
    n
  }
  df <- data.frame(x = 1:4, y = c(1, 3, 2, 4), f = c("a", "a", "b", "b"))
  # The annotation's data has no facet variable: it is drawn in both panels.
  for (ann in list(
    data.frame(x = 2.5, y = 2.5, s = NA_real_),
    data.frame(x = NA_real_, y = 2.5, s = 1)
  )) {
    p <- vplot(df) |>
      mark_point(x = x, y = y) |>
      mark_point(data = ann, x = x, y = y, size = s) |>
      facet_wrap(~f)
    expect_identical(removed(p), 1L)
    expect_identical(spec_diagnose(p)$report$missing, c(0L, 1L))
  }
})

test_that("a row both off a log axis and missing its size keeps its first reason", {
  df <- data.frame(x = c(1, -1, 3, 4), y = 1:4, s = c(1, NA, 3, 4))
  r <- suppressWarnings(spec_diagnose(
    vplot(df) |> mark_point(x = x, y = y, size = s) |> scale_x_log10()
  ))$report
  expect_identical(c(r$transform, r$missing, r$dropped), c(1L, 0L, 1L))
})

test_that("the dry-run scene rides on a diagnosis only when asked for and the spec is fine", {
  p <- vplot(mtcars[1:10, ]) |> mark_point(x = wt, y = mpg)
  good <- .spec_diagnose(
    spec_to_json(p),
    data = mtcars[1:10, ],
    keep_scene = TRUE
  )
  expect_true(good$ok)
  expect_s3_class(attr(good, "scene"), "vellum::vellum_scene")
  bad <- .spec_diagnose(
    spec_to_json(p),
    data = data.frame(a = 1),
    keep_scene = TRUE
  )
  expect_false(bad$ok)
  expect_null(attr(bad, "scene"))
  # spec_diagnose() itself keeps no scene
  plain <- spec_diagnose(spec_to_json(p), data = mtcars[1:10, ])
  expect_true(plain$ok)
  expect_null(attr(plain, "scene"))
})
