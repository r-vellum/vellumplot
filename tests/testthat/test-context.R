# The draw contexts (R/context.R). A compile's state lives in a context
# owned by the compile, a plot's in a child context owned by its draw; nothing
# is kept in the package between compiles, and a compile nested in another
# (a plot compiled inside a mark) neither wipes nor joins the outer one.

# Everything the package keeps in its namespace environments, but the caches
# of pure functions (fonts, brands, palettes, themes, the default coord;
# see R/context.R).
ctx_pkg_state <- function() {
  ns <- asNamespace("vellumplot")
  nm <- ls(ns, all.names = TRUE)
  envs <- nm[vapply(nm, function(n) is.environment(get(n, envir = ns)), NA)]
  envs <- setdiff(
    envs,
    c(
      ".__NAMESPACE__.",
      ".__S3MethodsTable__.",
      ".font_cache",
      ".brand_cache",
      ".pal_cache",
      ".theme_cache",
      ".coord_default"
    )
  )
  lapply(stats::setNames(envs, envs), function(n) {
    as.list(get(n, envir = ns), all.names = TRUE, sorted = TRUE)
  })
}

ctx_data <- function() {
  d <- mtcars
  d$model <- rownames(mtcars)
  d$cyl_f <- factor(d$cyl)
  d
}

ctx_plot <- function(x = "wt", y = "mpg", keyed = TRUE) {
  aes <- list(x = as.name(x), y = as.name(y), color = quote(cyl_f))
  if (keyed) {
    aes$data_id <- quote(model)
  }
  do.call(mark_point, c(list(vplot(ctx_data(), width = 5, height = 3)), aes))
}

# A plot compiled inside another compile: interactive in its own way (a
# selection condition, a tooltip), with a title band.
ctx_inner <- function() {
  vplot(ctx_data(), width = 3, height = 2) |>
    mark_point(
      x = hp,
      y = qsec,
      tooltip = model,
      color = condition("pick", cyl_f, "grey80")
    ) |>
    labs(title = "Inner")
}

# Evaluate `code` with every point layer compiling `inner` first: a nested
# compile inside a mark. The compiled scenes are collected in `got$scenes`.
with_nested <- function(inner, code, got = new.env()) {
  orig <- vellumplot:::.emit_point
  busy <- FALSE
  got$scenes <- list()
  local_fresh_registries()
  local_mocked_bindings(
    .emit_point = function(scene, L, scales) {
      if (!busy) {
        busy <<- TRUE
        on.exit(busy <<- FALSE)
        got$scenes <- c(got$scenes, list(vellum::as_vellum_scene(inner)))
      }
      orig(scene, L, scales)
    }
  )
  code
}

svg_of <- function(scene) vellum::vl_scene_svg(scene)

test_that("no draw state survives a compile, even one that fails", {
  p <- ctx_plot()
  df <- data.frame(g = c("a", "b"))
  df$v <- list(1:5, 5:1)
  spark <- vtable(df, spark = list(v = "line"))
  host <- ctx_plot(keyed = FALSE) |>
    annotate("grob", x = 3, y = 20, grob = ctx_plot(), width = 70, height = 50)
  before <- ctx_pkg_state()
  expect_null(vellumplot:::.ctx_now())
  for (x in list(p, host, hconcat(p, inset(p, p)), spark)) {
    # (the small inset leaves out its axis titles with a warning)
    suppressWarnings(vellum::as_vellum_scene(x))
    expect_identical(ctx_pkg_state(), before)
  }
  d <- data.frame(s = rep(c("A", "B"), each = 3), x = c(1, 2, 3, 3, 2, 1))
  d$y <- 1:6
  a <- vplot(d, width = 3, height = 2, dpi = 50) |>
    mark_point(x = x, y = y) |>
    labs(title = "State {closest_state}") |>
    transition_states(s, wrap = FALSE, state_length = 0)
  suppressWarnings(animate(a, nframes = 3))
  expect_identical(ctx_pkg_state(), before)
  # a compile that fails half-way (in its second cell) leaves nothing either
  bad <- vplot(ctx_data(), width = 4, height = 3) |>
    mark_point(x = wt, y = nope)
  for (x in list(bad, hconcat(p, bad), concat(p, bad, ncol = 2))) {
    expect_error(vellum::as_vellum_scene(x))
    expect_identical(ctx_pkg_state(), before)
  }
  expect_null(vellumplot:::.ctx_now())
  # the old package-global stores are gone
  ns <- asNamespace("vellumplot")
  for (nm in c(".mark_ctx", ".overrun_ctx", ".repel_glyph_ctx")) {
    expect_false(exists(nm, envir = ns, inherits = FALSE), label = nm)
  }
})

test_that("a plot draws in its own context, a child of the compile's", {
  seen <- list()
  orig <- vellumplot:::.compile_marks
  local_mocked_bindings(
    .compile_marks = function(scene, ...) {
      seen[[length(seen) + 1L]] <<- vellumplot:::.ctx_plot()
      orig(scene, ...)
    }
  )
  cc <- vellumplot:::.compile_ctx(overrun = vellumplot:::.ctx_overrun())
  vellumplot:::.compile_composition(
    hconcat(ctx_plot(), ctx_plot("hp", "qsec", keyed = FALSE)),
    ctx = cc
  )
  expect_length(seen, 2L)
  # one plot context per cell, never shared, both children of the compile's
  expect_false(identical(seen[[1]], seen[[2]]))
  for (pc in seen) {
    expect_s3_class(pc, "vellumplot_plot_ctx")
    expect_identical(pc$compile, cc)
  }
  expect_identical(seen[[1]]$scope$path, "cell-1")
  expect_identical(seen[[2]]$scope$path, "cell-2")
  # the lint scales are kept per cell, with the cell's scope
  expect_identical(
    lapply(cc$lint$cells, function(x) x$scope$path),
    list("cell-1", "cell-2")
  )
})

test_that("a nested compile inside a mark leaves the outer compile intact", {
  inner <- ctx_inner()
  comp <- hconcat(ctx_plot(), ctx_plot("hp", "qsec"))
  ref_cc <- vellumplot:::.compile_ctx(overrun = vellumplot:::.ctx_overrun())
  ref <- vellumplot:::.compile_composition(comp, ctx = ref_cc)
  cc <- vellumplot:::.compile_ctx(overrun = vellumplot:::.ctx_overrun())
  got <- new.env()
  out <- with_nested(
    inner,
    vellumplot:::.compile_composition(comp, ctx = cc),
    got
  )
  expect_length(got$scenes, 2L)
  # its provenance is neither wiped by the nested compile nor joined by the
  # nested compile's entries; the grob ids and keys do not move
  expect_identical(
    attr(out, "vellumplot_provenance"),
    attr(ref, "vellumplot_provenance")
  )
  expect_identical(svg_of(out), svg_of(ref))
  # its lint scales: one entry per cell, none from the nested compile
  expect_identical(
    lapply(cc$lint$cells, function(x) x$scope$path),
    list("cell-1", "cell-2")
  )
  # ... and the nested scene is what the inner plot compiles to on its own:
  # it keeps its own provenance (a nested compile's never merges into the
  # outer scene's), with no outer key prefix or interaction
  alone <- vellum::as_vellum_scene(inner)
  for (s in got$scenes) {
    expect_identical(svg_of(s), svg_of(alone))
    expect_identical(
      attr(s, "vellumplot_provenance"),
      attr(alone, "vellumplot_provenance")
    )
  }
})

test_that("a nested compile leaves an animation's accumulators intact", {
  d <- data.frame(
    s = rep(c("A", "B"), each = 3),
    x = c(1, 2, 3, 3, 2, 1),
    y = 1:6
  )
  a <- vplot(d, width = 3, height = 2, dpi = 50) |>
    mark_point(x = x, y = y) |>
    mark_text(x = x, y = y, label = "{closest_state}") |>
    labs(title = "State {closest_state}") |>
    transition_states(s, wrap = FALSE, state_length = 0)
  run <- function() suppressWarnings(animate(a, nframes = 3))
  ref <- run()
  got <- new.env()
  out <- with_nested(ctx_inner(), run(), got)
  expect_gt(length(got$scenes), 0L)
  # the keyframes, their identity keys and the frame-variable record (title
  # bands, templated labels) are what they are without the nested compile
  expect_identical(lapply(out@scenes, svg_of), lapply(ref@scenes, svg_of))
  drop_env <- function(ft) ft[setdiff(names(ft), "env")]
  expect_identical(drop_env(out@frame_text), drop_env(ref@frame_text))
  expect_true(length(ref@frame_text$bands) > 0L)
  expect_true(length(ref@frame_text$labels) > 0L)
  # and the nested compile is a plain plot: no animation keys leak into it
  alone <- vellum::as_vellum_scene(ctx_inner())
  for (s in got$scenes) {
    expect_identical(svg_of(s), svg_of(alone))
  }
})

test_that("two compiles interleaved through a mark-plot share no interaction", {
  # the host's points, and the keyed plot it draws as a mark, each compile
  # another interactive plot while they draw
  host <- ctx_plot(keyed = FALSE) |>
    annotate("grob", x = 3, y = 20, grob = ctx_plot(), width = 70, height = 50)
  ref <- vellum::as_vellum_scene(host)
  got <- new.env()
  out <- with_nested(ctx_inner(), vellum::as_vellum_scene(host), got)
  expect_length(got$scenes, 2L)
  expect_identical(svg_of(out), svg_of(ref))
  expect_identical(
    attr(out, "vellumplot_provenance"),
    attr(ref, "vellumplot_provenance")
  )
  # the nested compile's scenes carry neither the mark-plot's scope nor the
  # host's state
  alone <- vellum::as_vellum_scene(ctx_inner())
  for (s in got$scenes) {
    expect_identical(svg_of(s), svg_of(alone))
    expect_false(grepl("mark-1", svg_of(s), fixed = TRUE))
  }
})

test_that("lint scales are kept per plot draw with the plot's scope", {
  # The grammar lint (.lint_cells()) reads these: one entry per plot draw, in
  # draw order, scoped as the plot's viewports are
  scopes <- function(cc) lapply(cc$lint$cells, function(x) x$scope$path)
  p <- ctx_plot()
  q <- ctx_plot("hp", "qsec", keyed = FALSE)
  comp_scopes <- function(comp) {
    cc <- vellumplot:::.compile_ctx(overrun = vellumplot:::.ctx_overrun())
    # (a small inset leaves out its x title with a warning)
    suppressWarnings(vellumplot:::.compile_composition(comp, ctx = cc))
    scopes(cc)
  }
  # an independent composition: one per cell
  expect_identical(
    comp_scopes(concat(
      p,
      q,
      design = list(area(1, 1, 1, 1), area(1, 2, 1, 2))
    )),
    list("cell-1", "cell-2")
  )
  # an inset: under its base plot's cell; drawn inside the base plot's
  # draw, it finishes first
  expect_identical(
    comp_scopes(inset(p, q, left = 0.5, bottom = 0.5)),
    list(c("cell-1", "inset-1"), "cell-1")
  )
  # a plot drawn as a mark: the mark-plot (finished first) under its host,
  # then the host at the root
  host <- q |>
    annotate("grob", x = 150, y = 20, grob = p, width = 70, height = 50)
  cc <- vellumplot:::.compile_ctx()
  vellumplot:::.compile_plot(host, ctx = cc)
  expect_identical(scopes(cc), list("mark-1", character()))
})

test_that("each animation keyframe is compiled in a context of its own", {
  d <- data.frame(
    s = rep(c("A", "B", "C"), each = 3),
    x = c(1, 2, 3, 3, 2, 1, 2, 2, 2),
    y = 1:9
  )
  a <- vplot(d, width = 3, height = 2, dpi = 50) |>
    mark_point(x = x, y = y) |>
    transition_states(s, wrap = FALSE, state_length = 0)
  an <- suppressWarnings(animate(a, nframes = 3))
  for (s in an@scenes) {
    ids <- vapply(attr(s, "vellumplot_provenance"), `[[`, "", "id")
    # the grob counter starts again at every keyframe
    expect_identical(ids, sprintf("layer-1-point-g%d", seq_along(ids)))
  }
})

test_that("the legend group carries the plot's sketch and legend keying", {
  plain <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
  g <- .ctx_legend(plain)
  expect_null(g$sketch)
  expect_false(g$interactive)
  sk <- .ctx_legend(plain |> theme_sketch())
  expect_s3_class(sk$sketch, "vellum_sketch")
  # a figure level has no plot: it says itself whether its legend is keyed
  expect_true(.ctx_legend(NULL, interactive = TRUE)$interactive)
  expect_false(.ctx_legend(NULL)$interactive)
  expect_identical(.plot_ctx(NULL, plain)$legend, g)
})
