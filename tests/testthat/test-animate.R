# Keyframe animation grammar: transition_states() / ease_aes() / animate() /
# anim_save(), plus the frozen-scale (non-reactive) guardrail.

test_that("transition_states() records a TransitionSpec", {
  p <- cars_pts() |>
    transition_states(
      cyl,
      transition_length = 2,
      state_length = 0.5,
      wrap = FALSE
    )
  expect_true(S7::S7_inherits(p@transition, vellumplot:::TransitionSpec))
  expect_equal(p@transition@transition_length, 2)
  expect_equal(p@transition@state_length, 0.5)
  expect_false(p@transition@wrap)
  expect_true(rlang::is_quosure(p@transition@var))
})

test_that("transition_states() validates its arguments", {
  p <- cars_pts()
  expect_error(transition_states(p, cyl, transition_length = 0), "positive")
  expect_error(transition_states(p, cyl, state_length = -1), "non-negative")
})

test_that("ease_aes() sets and validates the easing", {
  p <- cars_pts() |> ease_aes("cubic-in-out")
  expect_equal(p@ease@default, "cubic-in-out")
  expect_error(ease_aes(p, "wobble"), "Unknown easing")
  expect_error(ease_aes(p, "cubic-sideways"), "Unknown easing")
})

test_that("ease_aes() takes per-class easings and validates each", {
  p <- cars_pts()
  e <- ease_aes(p, "cubic-in-out", color = "linear", size = "sine-out")@ease
  expect_equal(e@default, "cubic-in-out")
  expect_equal(e@color, "linear")
  expect_equal(e@size, "sine-out")
  # Unset classes stay NA and resolve to the default.
  expect_true(is.na(e@position))
  expect_true(is.na(e@alpha))
  cls <- vellumplot:::.ease_classes(e)
  expect_equal(cls$position, "cubic-in-out")
  expect_equal(cls$alpha, "cubic-in-out")
  expect_equal(cls$color, "linear")
  expect_error(ease_aes(p, "linear", size = "wobble"), "Unknown easing")
})

test_that("ease_aes() accepts colour as an alias but not both spellings", {
  p <- cars_pts()
  expect_equal(ease_aes(p, colour = "sine-in")@ease@color, "sine-in")
  expect_error(ease_aes(p, color = "linear", colour = "linear"), "not both")
})

test_that(".ease_classes() falls back to the default for every class", {
  cls <- vellumplot:::.ease_classes(EaseSpec(default = "bounce-out"))
  expect_equal(unname(unlist(cls)), rep("bounce-out", 4))
  # A NULL spec is the un-eased plot: linear everywhere.
  expect_equal(
    unname(unlist(vellumplot:::.ease_classes(NULL))),
    rep("linear", 4)
  )
})

test_that(".anim_schedule emits one fraction vector per class", {
  # A single easing name (the pre-per-aesthetic call form) must give four
  # identical schedules -- that is what keeps existing animations unchanged.
  one <- vellumplot:::.anim_schedule(
    3,
    30,
    "cubic-in-out",
    c(1, 1),
    1,
    wrap = FALSE
  )
  expect_equal(one$frac_col, one$frac)
  expect_equal(one$frac_size, one$frac)
  expect_equal(one$frac_alpha, one$frac)

  # Split curves: position eased, everything else linear. Same segments and same
  # endpoints, different interiors.
  split <- vellumplot:::.anim_schedule(
    3,
    30,
    list(
      position = "cubic-in-out",
      color = "linear",
      size = "linear",
      alpha = "linear"
    ),
    c(1, 1),
    1,
    wrap = FALSE
  )
  expect_equal(split$seg, one$seg)
  expect_equal(split$frac, one$frac) # position keeps the cubic curve
  expect_false(isTRUE(all.equal(split$frac_col, split$frac)))
  expect_equal(range(split$frac_col), c(0, 1))
  # A cubic-in-out lags a linear curve over the first half of a transition, so
  # the difference has a direction, not just a magnitude.
  mid <- split$frac_col > 0 & split$frac_col < 0.5
  expect_true(all(split$frac[mid] <= split$frac_col[mid] + 1e-9))
})

test_that("animate() carries per-class easings onto the animation", {
  p <- cars_pts() |>
    transition_states(cyl) |>
    ease_aes("cubic-in-out", alpha = "linear")
  a <- quiet_animate(p, nframes = 6, fps = 10)
  expect_equal(vellumplot:::.anim_easings(a)$position, "cubic-in-out")
  expect_equal(vellumplot:::.anim_easings(a)$alpha, "linear")
})

test_that("an animation with no easing_aes resolves to a single curve", {
  # `easing_aes` is empty on a hand-built animation (and on any object made
  # before per-class easing existed); every class falls back to `easing`.
  p <- cars_pts() |> transition_states(cyl)
  a <- quiet_animate(p, nframes = 4, fps = 10)
  a@easing <- "sine-in"
  a@easing_aes <- list()
  expect_equal(unname(unlist(vellumplot:::.anim_easings(a))), rep("sine-in", 4))
})

test_that("a per-class easing changes the rendered frames", {
  # End to end, through the engine. The fixture matters: every state holds the
  # same four bars, so the marks *match* across keyframes and genuinely tween.
  # (With a differing row set per state nothing matches, the tween only snaps at
  # the halfway point, and every monotone curve crosses that at the same frame --
  # so the output would be identical no matter how it was eased.)
  d <- data.frame(
    g = rep(letters[1:4], 3),
    t = rep(1:3, each = 4),
    v = c(1, 3, 2, 4, 4, 1, 3, 2, 2, 4, 1, 3)
  )
  base <- vplot(d) |>
    mark_bar(x = g, y = v, fill = v) |>
    transition_states(t, state_length = 0)
  write_gif <- function(p) {
    f <- withr::local_tempfile(fileext = ".gif", .local_envir = parent.frame())
    anim_save(f, animate(p, nframes = 20, fps = 10))
    readBin(f, "raw", 5e6)
  }
  uniform <- write_gif(ease_aes(base, "cubic-in-out"))
  # Bar heights are positional and the fill is a continuous colour, so each of
  # these two classes moves independently of the other.
  expect_false(identical(
    uniform,
    write_gif(ease_aes(base, "cubic-in-out", position = "linear"))
  ))
  expect_false(identical(
    uniform,
    write_gif(ease_aes(base, "cubic-in-out", color = "linear"))
  ))
  # Back-compat: spelling out the same curve for all four classes must render
  # byte-identically to the single-curve form.
  expect_identical(
    uniform,
    write_gif(ease_aes(
      base,
      "cubic-in-out",
      position = "cubic-in-out",
      color = "cubic-in-out",
      size = "cubic-in-out",
      alpha = "cubic-in-out"
    ))
  )
})

test_that("easing functions hit their endpoints and stay monotone", {
  for (e in c(
    "linear",
    "cubic-in-out",
    "sine-out",
    "elastic-in",
    "bounce-out",
    "back-in-out"
  )) {
    expect_equal(vellumplot:::.ease_apply(0, e), 0, tolerance = 1e-9, info = e)
    expect_equal(vellumplot:::.ease_apply(1, e), 1, tolerance = 1e-9, info = e)
  }
  # linear is the identity; cubic-in-out is symmetric about (0.5, 0.5).
  tt <- seq(0, 1, by = 0.1)
  expect_equal(vellumplot:::.ease_apply(tt, "linear"), tt)
  expect_equal(
    vellumplot:::.ease_apply(0.5, "cubic-in-out"),
    0.5,
    tolerance = 1e-9
  )
})

test_that(".anim_schedule spans the keyframes within [0, 1]", {
  s <- vellumplot:::.anim_schedule(3, 30, "linear", c(1, 1), 1, wrap = FALSE)
  expect_equal(length(s$seg), 30L)
  expect_equal(length(s$seg), length(s$frac))
  expect_true(all(s$seg %in% 1:2)) # K-1 segments, no wrap
  expect_true(all(s$frac >= 0 & s$frac <= 1))
  # wrap adds a segment K -> K+1
  sw <- vellumplot:::.anim_schedule(3, 30, "linear", c(1, 1, 1), 1, wrap = TRUE)
  expect_true(max(sw$seg) == 3L)
  # per-segment weights allocate frames proportionally (no holds)
  wt <- vellumplot:::.anim_schedule(3, 40, "linear", c(1, 3), 0, wrap = FALSE)
  expect_equal(sum(wt$seg == 1L), 10L)
  expect_equal(sum(wt$seg == 2L), 30L)
})

test_that("transition_time weights frames by the time gap", {
  # Integer times (e.g. years) are the common case; the gap weights must still be
  # doubles for the animation object.
  d <- data.frame(
    t = rep(c(0L, 1L, 10L), each = 2),
    x = c(1, 2, 2, 3, 5, 6),
    y = 1:6
  )
  p <- vplot(d) |> mark_point(x = x, y = y) |> transition_time(t)
  expect_equal(p@transition@kind, "time")
  a <- animate(p, nframes = 30)
  expect_equal(a@states, c("0", "1", "10"))
  expect_equal(a@seg_weights, c(1, 9)) # gaps between 0, 1, 10
  expect_type(a@seg_weights, "double")
  expect_false(a@wrap)
})

test_that("transition_time needs a numeric, Date or POSIXct column", {
  d <- data.frame(g = rep(letters[1:2], each = 2), x = 1:4, y = 1:4)
  p <- vplot(d) |> mark_point(x = x, y = y) |> transition_time(g)
  expect_error(animate(p), "numeric, Date or POSIXct time column")
})

test_that("animate() compiles one keyframe per state", {
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, color = factor(cyl)) |>
    transition_states(cyl)
  a <- quiet_animate(p, nframes = 12, fps = 10)
  expect_true(S7::S7_inherits(a, vellumplot:::vellum_animation))
  expect_equal(a@states, c("4", "6", "8"))
  expect_length(a@scenes, 3L)
})

test_that("an animation evaluates its mappings on the whole data, not per state", {
  # as gganimate does: the bins of `cut(hp, 3)` span every state
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, color = cut(hp, 3)) |>
    transition_states(cyl)
  a <- quiet_animate(p, nframes = 6)
  bins <- grep("^\\(", svg_labels(a@scenes[[1]]), value = TRUE)
  expect_setequal(bins, c("(51.7,146]", "(146,241]", "(241,335]"))
})

test_that("animate() rejects specs it cannot animate", {
  no_tr <- cars_pts()
  expect_error(animate(no_tr), "transition_states")

  # (a faceted plot animates; per-panel scales are refused, below)

  # a genuinely single-state column
  d1 <- transform(mtcars, only = 1)
  single <- vplot(d1) |> mark_point(x = wt, y = mpg) |> transition_states(only)
  expect_error(animate(single), "at least 2 states")
})

test_that("scales are frozen across keyframes (the non-reactive guardrail)", {
  p <- cars_pts() |> transition_states(cyl)
  a <- quiet_animate(p, nframes = 6)

  # Every keyframe shares one frozen set of axis breaks, even though the per-state
  # data ranges differ wildly (cyl 4 is light, cyl 8 is heavy).
  ref <- svg_labels(a@scenes[[1]])
  expect_equal(svg_labels(a@scenes[[2]]), ref)
  expect_equal(svg_labels(a@scenes[[3]]), ref)

  # Contrast: compiling those states independently would move the breaks.
  i4 <- vplot(mtcars[mtcars$cyl == 4, ]) |> mark_point(x = wt, y = mpg)
  i8 <- vplot(mtcars[mtcars$cyl == 8, ]) |> mark_point(x = wt, y = mpg)
  expect_false(identical(svg_labels(i4), svg_labels(i8)))
})

test_that("data_id carries element identity through to the keyframes (enter/exit)", {
  # Element "z" exists only in state 2, so it enters; "a"/"b" persist. The Rust
  # tween keys off these to fade z in (per-element enter/exit tested in vellum);
  # here we assert the identity plumbing: keys reach each keyframe scene.
  d <- data.frame(
    st = c(1, 1, 2, 2, 2),
    id = c("a", "b", "a", "b", "z"),
    x = c(0.2, 0.5, 0.2, 0.5, 0.8),
    y = 0.5
  )
  a <- vplot(d) |>
    mark_point(x = x, y = y, data_id = id, size = 8) |>
    transition_states(st, wrap = FALSE) |>
    animate(nframes = 4)

  keys <- function(sc) {
    sort(stats::na.omit(vellum::vl_scene_model(sc)$elements$key))
  }
  # keyed per layer ("l<layer>|"), so two layers never match each other's marks
  expect_setequal(keys(a@scenes[[1]]), c("l1|a", "l1|b"))
  expect_setequal(keys(a@scenes[[2]]), c("l1|a", "l1|b", "l1|z")) # z enters

  skip_if_not_installed("magick")
  gif <- withr::local_tempfile(fileext = ".gif")
  anim_save(gif, a)
  expect_true(file.exists(gif))
})

# Elements of a keyframe scene, by mark kind (scene model).
reveal_elems <- function(scene) {
  scene_model_of(scene)$elements
}

test_that("transition_reveal() reveals the rows along `along`, frame by frame", {
  d <- data.frame(t = 1:10, y = (1:10)^2)
  p <- vplot(d) |>
    mark_line(x = t, y = y) |>
    mark_point(x = t, y = y) |>
    transition_reveal(t)
  expect_equal(p@transition@kind, "reveal")
  a <- animate(p, nframes = 7)
  # One keyframe per frame, and the schedule lands exactly on each of them.
  expect_length(a@scenes, 7L)
  sch <- vellumplot:::.anim_schedule(
    7,
    a@nframes,
    vellumplot:::.anim_easings(a),
    a@seg_weights,
    a@state_length,
    a@wrap
  )
  expect_equal(sch$seg, c(1:6, 6))
  expect_equal(sch$frac, c(rep(0, 6), 1))
  # Cutoffs 1, 2.5, 4, ..., 10: a point appears once it is reached.
  npts <- vapply(
    a@scenes,
    function(s) sum(reveal_elems(s)$mark == "point"),
    integer(1)
  )
  expect_equal(npts, as.integer(floor(seq(1, 10, length.out = 7))))
  # The background and gridlines are drawn whole on every frame.
  grid <- function(s) {
    e <- reveal_elems(s)
    sum(e$mark %in% c("rect", "segment") & !is.na(e$panel))
  }
  g <- vapply(a@scenes, grid, integer(1))
  expect_true(all(g == g[7]))
})

test_that("a revealed line ends on an interpolated leading point", {
  d <- data.frame(t = c(0, 10), x = c(0, 100), y = c(0, 50))
  r <- vellumplot:::.reveal_rows(d, d$t, 2.5, lead = c("", ""))
  expect_equal(nrow(r), 2L)
  expect_equal(r$t, c(0, 2.5))
  expect_equal(r$x, c(0, 25))
  expect_equal(r$y, c(0, 12.5))
  # Without `lead` (points), only the rows reached.
  expect_equal(nrow(vellumplot:::.reveal_rows(d, d$t, 2.5)), 1L)
  # Groups interpolate separately and each lead sits after its group's rows.
  d2 <- data.frame(
    t = c(1, 2, 3, 1, 2, 3),
    y = c(1, 2, 3, 10, 20, 30),
    g = rep(c("a", "b"), each = 3)
  )
  r2 <- vellumplot:::.reveal_rows(d2, d2$t, 1.5, lead = d2$g)
  expect_equal(r2$g, c("a", "a", "b", "b"))
  expect_equal(r2$y, c(1, 1.5, 10, 15))
  # A Date column keeps its class.
  d3 <- data.frame(t = as.Date("2020-01-01") + c(0, 10), y = c(0, 1))
  r3 <- vellumplot:::.reveal_rows(
    d3,
    as.double(d3$t),
    as.double(as.Date("2020-01-06")),
    lead = c("", "")
  )
  expect_s3_class(r3$t, "Date")
  expect_equal(r3$t[2], as.Date("2020-01-06"))
})

test_that("transition_reveal() follows `along`, not the x axis", {
  # A spiral revealed along its parameter: the drawn ink grows outwards from
  # the centre instead of wiping in from the left edge.
  skip_if_not_installed("png")
  tt <- seq(0, 4 * pi, length.out = 100)
  sp <- data.frame(t = tt, x = tt * cos(tt), y = tt * sin(tt))
  a <- vplot(sp) |>
    mark_path(x = x, y = y, linewidth = 2) |>
    transition_reveal(t) |>
    animate(nframes = 5)
  ink_cols <- function(s) {
    f <- withr::local_tempfile(fileext = ".png")
    vellum::vl_render(vellum::as_vellum_scene(s), f)
    arr <- png::readPNG(f)
    e <- reveal_elems(s)
    pr <- e[e$mark == "rect" & e$panel == "panel-1-1", ][1, ]
    cols <- seq(ceiling(pr$x0) + 2, floor(pr$x1) - 2)
    rows <- seq(ceiling(pr$y0) + 2, floor(pr$y1) - 2)
    cols[range(which(colSums(arr[rows, cols, 1] < 0.3) > 0))]
  }
  ext <- lapply(a@scenes[2:5], ink_cols)
  width <- vapply(ext, diff, numeric(1))
  expect_true(all(diff(width) > 0))
  # Not a left-to-right wipe: the rows revealed at t = pi are the inner turn,
  # which doesn't reach the spiral's leftmost x (a wipe would start there).
  # Asserted on the data, not on pixels, which differ across platforms.
  early <- vellumplot:::.reveal_rows(sp, sp$t, pi, lead = rep("", 100))
  expect_gt(min(early$x), min(sp$x) + 1)
  # The middle frame holds only the rows with t <= cutoff: drawn by the path
  # data, so its extent is that of the inner turns.
  spec_mid <- vellumplot:::.reveal_rows(sp, sp$t, 2 * pi, lead = rep("", 100))
  expect_true(all(spec_mid$t <= 2 * pi + 1e-12))
  expect_equal(max(spec_mid$t), 2 * pi)
})

test_that("transition_reveal() works under coord_flip() and a reversed scale", {
  d <- data.frame(t = 1:20, v = sin(1:20))
  for (p in list(
    vplot(d) |>
      mark_line(x = t, y = v) |>
      mark_point(x = t, y = v) |>
      coord_flip(),
    vplot(d) |>
      mark_line(x = t, y = v) |>
      mark_point(x = t, y = v) |>
      scale_x_reverse()
  )) {
    a <- p |> transition_reveal(t) |> animate(nframes = 5)
    npts <- vapply(
      a@scenes,
      function(s) sum(reveal_elems(s)$mark == "point"),
      integer(1)
    )
    expect_equal(npts, as.integer(floor(seq(1, 20, length.out = 5))))
  }
})

test_that("transition_reveal() keeps a layer without `along` whole and rejects a discrete along", {
  d <- data.frame(t = 1:10, y = 1:10)
  ref <- data.frame(h = 5)
  a <- vplot(d) |>
    mark_point(x = t, y = y) |>
    mark_rule(yintercept = h, data = ref) |>
    transition_reveal(t) |>
    animate(nframes = 3)
  expect_length(a@scenes, 3L)
  d$s <- letters[1:10]
  expect_error(
    vplot(d) |>
      mark_point(x = t, y = y) |>
      transition_reveal(s) |>
      animate(nframes = 3),
    "numeric, Date or POSIXct"
  )
})

test_that("a revealed animation renders its frames", {
  skip_if_not_installed("png")
  d <- data.frame(t = 1:30, y = sin(seq(0, 6, length.out = 30)))
  a <- vplot(d) |>
    mark_line(x = t, y = y) |>
    transition_reveal(t) |>
    animate(nframes = 6)
  dir <- withr::local_tempdir()
  vellumplot:::.anim_render(a, dir, "frames")
  files <- sort(list.files(dir, pattern = "\\.png$", full.names = TRUE))
  expect_length(files, 6L)
  right_ink <- function(f) {
    arr <- png::readPNG(f)
    w <- dim(arr)[2]
    sum(arr[, (w / 2 + 1):w, 1] < 0.5)
  }
  ri <- vapply(files, right_ink, numeric(1))
  expect_lt(ri[1], ri[6])
})

test_that("anim_save() writes a GIF and an APNG", {
  skip_if_not_installed("magick")
  a <- cars_pts() |>
    transition_states(cyl) |>
    quiet_animate(nframes = 15, fps = 10)

  gif <- withr::local_tempfile(fileext = ".gif")
  expect_equal(anim_save(gif, a), gif)
  expect_equal(nrow(magick::image_info(magick::image_read(gif))), 15L)

  apng <- withr::local_tempfile(fileext = ".png")
  anim_save(apng, a)
  expect_true(file.exists(apng))
})

test_that("anim_save() takes the animation first with a warning", {
  a <- cars_pts(width = 3, height = 2) |>
    transition_states(cyl) |>
    quiet_animate(nframes = 4)
  f1 <- withr::local_tempfile(fileext = ".gif")
  f2 <- withr::local_tempfile(fileext = ".gif")
  anim_save(f1, a)
  expect_warning(
    expect_identical(anim_save(a, f2), f2),
    class = "vellumplot_anim_save_order"
  )
  expect_identical(
    readBin(f2, "raw", file.size(f2)),
    readBin(f1, "raw", file.size(f1))
  )
  # named arguments in either order need no warning
  expect_no_warning(anim_save(animation = a, filename = f2))
  expect_error(anim_save(f1, "not an animation"), "vellum_animation")
})

test_that("anim_save() writes an animated SVG", {
  a <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, color = factor(cyl)) |>
    transition_states(cyl) |>
    quiet_animate(nframes = 12, fps = 12)

  svg <- withr::local_tempfile(fileext = ".svg")
  expect_equal(anim_save(svg, a), svg)
  txt <- paste(readLines(svg, warn = FALSE), collapse = "\n")
  # a real, self-contained animated SVG: vector markup, a CSS frame cycle, and a
  # reduced-motion fallback (an accessibility requirement)
  expect_match(txt, "<svg")
  expect_match(txt, "@keyframes")
  expect_match(txt, "prefers-reduced-motion")
})

test_that("anim_save() advises a raster format for a dense .svg scene", {
  # each state (keyframe) carries ~1000 marks, past the advisory threshold
  dense <- data.frame(
    x = runif(2000),
    y = runif(2000),
    g = rep(c("a", "b"), 1000)
  )
  a <- vplot(dense) |>
    mark_point(x = x, y = y) |>
    transition_states(g) |>
    animate(nframes = 4)
  svg <- withr::local_tempfile(fileext = ".svg")
  expect_gt(vellumplot:::.anim_element_count(a), 800L)
  expect_message(anim_save(svg, a), "raster format")
})

test_that("anim_save() validates its inputs", {
  a <- cars_pts() |>
    transition_states(cyl) |>
    quiet_animate(nframes = 6)
  expect_error(
    anim_save(withr::local_tempfile(fileext = ".mp4"), a),
    "\\.gif.*\\.png.*\\.svg"
  )
  expect_error(anim_save("x.gif", mtcars), "vellum_animation")
})

test_that("anim_save() writes .apng and explains video/WebP", {
  a <- cars_pts() |>
    transition_states(cyl) |>
    quiet_animate(nframes = 4)
  f <- withr::local_tempfile(fileext = ".apng")
  anim_save(f, a)
  raw <- readBin(f, "raw", file.size(f))
  expect_identical(
    raw[1:8],
    as.raw(c(0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a))
  )
  expect_true(length(grepRaw("acTL", raw)) > 0) # an animated PNG
  # Upper-case extensions work too.
  f2 <- withr::local_tempfile(fileext = ".APNG")
  expect_no_error(anim_save(f2, a))

  err <- function(ext) {
    tryCatch(
      anim_save(withr::local_tempfile(fileext = ext), a),
      error = function(e) conditionMessage(e)
    )
  }
  expect_match(err(".mp4"), "no video encoder")
  expect_match(err(".mp4"), "ffmpeg")
  expect_match(err(".webm"), "no video encoder")
  expect_match(err(".webp"), "no WebP encoder")
  expect_match(err(".webp"), "magick")
  expect_match(err(".tiff"), "cannot write")
})

test_that("render_plot() writes an animation through anim_save()", {
  a <- cars_pts() |>
    transition_states(cyl) |>
    quiet_animate(nframes = 4)
  f <- withr::local_tempfile(fileext = ".gif")
  expect_identical(render_plot(a, f), f)
  expect_identical(readBin(f, "raw", 4), charToRaw("GIF8"))
  f2 <- withr::local_tempfile(fileext = ".gif")
  anim_save(f2, a)
  expect_identical(
    readBin(f, "raw", file.size(f)),
    readBin(f2, "raw", file.size(f2))
  )
  # an animation keeps the size it was animated at
  expect_error(render_plot(a, f, width = 3), "cannot resize an animation")
  expect_error(render_plot(a, f, scale = 2), "cannot resize an animation")
  expect_error(render_plot(a, withr::local_tempfile(fileext = ".mp4")), "Video")
})

test_that("render_plot() animates a plot with a transition written to .gif", {
  p <- cars_pts(width = 3, height = 2) |> transition_states(cyl)
  f <- withr::local_tempfile(fileext = ".gif")
  muffle_row_order(
    suppressWarnings(render_plot(p, f), classes = "vellumplot_anim_cut")
  )
  expect_identical(readBin(f, "raw", 4), charToRaw("GIF8"))
  # the frames take the size, dpi and scale given
  gif_dim <- function(f) {
    b <- as.integer(readBin(f, "raw", 10))
    c(b[7] + 256 * b[8], b[9] + 256 * b[10])
  }
  muffle_row_order(suppressWarnings(
    render_plot(
      p,
      f,
      width = 4,
      height = 3,
      units = "cm",
      dpi = 127,
      scale = 2
    ),
    classes = "vellumplot_anim_cut"
  ))
  expect_identical(gif_dim(f), c(400, 300))
  # a still format draws the plot with every state at once, and says so
  f2 <- withr::local_tempfile(fileext = ".png")
  expect_warning(render_plot(p, f2), class = "vellumplot_still_transition")
  expect_identical(readBin(f2, "raw", 4)[2:4], charToRaw("PNG"))
})

test_that("a layer's own data is filtered to each keyframe's state", {
  d <- data.frame(
    x = rep(1:4, 3),
    y = rep(1:4, 3),
    s = rep(c("A", "B", "C"), each = 4)
  )
  ann <- data.frame(x = 2, y = 2, s = c("A", "B", "C"), lab = c("a", "b", "c"))
  p <- vplot(d) |>
    mark_point(x = x, y = y) |>
    mark_text(x = x, y = y, label = lab, data = ann) |>
    transition_states(s)
  a <- animate(p, nframes = 6, fps = 10)
  expect_length(a@scenes, 3L)
  # the annotation layer keeps one row per keyframe, not all three at once
  tr <- p@transition
  for (lev in c("A", "B", "C")) {
    expect_equal(sum(vellumplot:::.layer_state_key(tr, ann) == lev), 1L)
  }
  # a layer whose data lacks the state column persists whole (NULL key)
  expect_null(vellumplot:::.layer_state_key(tr, data.frame(x = 1, y = 1)))
})

# ---- frame variables and Date/POSIXct times --------------------------------

# The title text of every frame of an animated SVG, in frame order.
svg_frame_titles <- function(a, pattern) {
  skip_if_not_installed("xml2")
  f <- withr::local_tempfile(fileext = ".svg")
  suppressMessages(anim_save(f, a))
  doc <- xml2::read_xml(f)
  frames <- xml2::xml_find_all(
    doc,
    "/*[local-name()='svg']/*[local-name()='g']"
  )
  vapply(
    frames,
    function(g) {
      tx <- xml2::xml_text(xml2::xml_find_all(g, ".//*[local-name()='text']"))
      hit <- grep(pattern, tx, value = TRUE)
      if (length(hit)) hit[[1]] else NA_character_
    },
    character(1)
  )
}

test_that("frame variables are substituted glue-style", {
  g <- vellumplot:::.glue_one
  e <- new.env()
  e$k <- 10
  expect_identical(
    g("Year {round(frame_time)}", list(frame_time = 1952.6), e),
    "Year 1953"
  )
  expect_identical(
    g("{{literal}} {frame} of {nframes}", list(frame = 2L, nframes = 9), e),
    "{literal} 2 of 9"
  )
  expect_identical(g("{frame * k}", list(frame = 3L), e), "30") # caller env behind the vars
  expect_identical(g("no braces", list(), e), "no braces")
  expect_error(g("{nope}", list(), e), "animation label")
})

test_that("a {frame_time} title updates on every frame, not only at keyframes", {
  skip_if_not_installed("xml2")
  d <- data.frame(
    t = rep(c(0, 10, 20), each = 2),
    x = rep(1:2, 3),
    y = c(1, 2, 2, 3, 3, 1)
  )
  a <- vplot(d) |>
    mark_point(x = x, y = y) |>
    labs(title = "t = {round(frame_time, 1)}") |>
    transition_time(t) |>
    animate(nframes = 9)
  expect_named(a@frame_text$bands, "title")
  got <- svg_frame_titles(a, "^t = ")
  # 9 frames evenly over 0..20: every frame shows its own time.
  expect_identical(got, paste("t =", round(seq(0, 20, length.out = 9), 1)))
})

test_that("state frame variables follow the schedule", {
  d <- data.frame(s = rep(c("a", "b", "c"), each = 2), x = rep(1:2, 3), y = 1:6)
  a <- vplot(d) |>
    mark_point(x = x, y = y) |>
    labs(
      title = "{closest_state}",
      subtitle = "{previous_state}>{next_state}"
    ) |>
    transition_states(s, wrap = TRUE) |>
    animate(nframes = 12)
  sch <- vellumplot:::.anim_schedule(
    3,
    12,
    "linear",
    a@seg_weights,
    a@state_length,
    a@wrap
  )
  v <- vellumplot:::.schedule_vars(a@frame_text, sch)
  closest <- vapply(v, `[[`, "", "closest_state")
  prev <- vapply(v, `[[`, "", "previous_state")
  nxt <- vapply(v, `[[`, "", "next_state")
  moving <- vapply(v, `[[`, NA, "transitioning")
  # Held frames: all three equal; moving: from -> to, closest flips at 0.5.
  expect_true(all(prev[!moving] == nxt[!moving]))
  expect_true(all(ifelse(
    sch$frac[moving] < 0.5,
    closest[moving] == prev[moving],
    closest[moving] == nxt[moving]
  )))
  # The wrap's last move goes back to the first state.
  last_move <- max(which(moving))
  expect_identical(c(prev[last_move], nxt[last_move]), c("c", "a"))
  expect_identical(vapply(v, `[[`, 0, "progress"), (1:12) / 12)

  skip_if_not_installed("xml2")
  got <- svg_frame_titles(a, "^[abc]$")
  expect_identical(got, closest)
})

test_that("transition_time() accepts Date and POSIXct times", {
  d <- data.frame(
    t = rep(as.Date("2020-01-01") + c(0, 31, 59), each = 3),
    x = rep(1:3, 3),
    y = c(1, 2, 3, 2, 3, 4, 3, 4, 5)
  )
  a <- vplot(d) |>
    mark_point(x = x, y = y) |>
    labs(title = "{format(frame_time, '%Y-%m-%d')}") |>
    transition_time(t) |>
    animate(nframes = 10)
  expect_length(a@scenes, 3L)
  expect_identical(
    a@states,
    as.character(as.double(as.Date("2020-01-01") + c(0, 31, 59)))
  )
  # Segments weighted by the day gaps, as for a numeric time.
  expect_equal(a@seg_weights, c(31, 28))
  sch <- vellumplot:::.anim_schedule(3, 10, "linear", a@seg_weights, 0, FALSE)
  v <- vellumplot:::.schedule_vars(a@frame_text, sch)
  ft <- lapply(v, `[[`, "frame_time")
  expect_s3_class(ft[[1]], "Date")
  expect_equal(ft[[1]], as.Date("2020-01-01"))
  expect_equal(ft[[10]], as.Date("2020-02-29"))

  d$p <- as.POSIXct(d$t, tz = "UTC") + 3600
  a2 <- vplot(d) |>
    mark_point(x = x, y = y) |>
    labs(title = "{frame_time}") |>
    transition_time(p) |>
    animate(nframes = 5)
  v2 <- vellumplot:::.schedule_vars(
    a2@frame_text,
    vellumplot:::.anim_schedule(3, 5, "linear", a2@seg_weights, 0, FALSE)
  )
  expect_s3_class(v2[[1]]$frame_time, "POSIXct")
  expect_identical(attr(v2[[1]]$frame_time, "tzone"), "UTC")
  expect_equal(
    v2[[5]]$frame_time,
    as.POSIXct("2020-02-29 01:00:00", tz = "UTC")
  )

  d$f <- factor(d$t)
  expect_error(
    vplot(d) |> mark_point(x = x, y = y) |> transition_time(f) |> animate(),
    "numeric, Date or POSIXct"
  )
})

test_that("a reveal's {frame_along} label is compiled into each frame", {
  d <- data.frame(t = 1:9, y = 1:9)
  a <- vplot(d) |>
    mark_line(x = t, y = y) |>
    labs(title = "along {frame_along} ({frame}/{nframes})") |>
    transition_reveal(t) |>
    animate(nframes = 5)
  f <- withr::local_tempfile(fileext = ".svg")
  vellum::vl_render(vellum::as_vellum_scene(a@scenes[[3]]), f)
  expect_true(any(grepl(
    "along 5 (3/5)",
    readLines(f, warn = FALSE),
    fixed = TRUE
  )))
})

test_that("a plot without frame variables keeps no frame text", {
  d <- data.frame(s = rep(1:2, each = 2), x = 1:4, y = 1:4)
  a <- vplot(d) |>
    mark_point(x = x, y = y) |>
    labs(title = "Plain") |>
    transition_states(s) |>
    animate(nframes = 4)
  expect_length(a@frame_text, 0L)
  sch <- vellumplot:::.anim_schedule(
    2,
    4,
    "linear",
    a@seg_weights,
    a@state_length,
    a@wrap
  )
  expect_null(vellumplot:::.frame_text(a, sch))
})

# ---- facets ----------------------------------------------------------------

test_that("a faceted animation keeps every panel in every frame", {
  d <- data.frame(
    s = rep(c("A", "B", "C"), each = 4),
    p = c("x", "x", "y", "y", "x", "x", "x", "x", "y", "y", "y", "x"),
    id = rep(1:4, 3),
    v = c(1, 2, 3, 4, 2, 3, 4, 1, 4, 3, 2, 1)
  )
  a <- expect_no_warning(
    vplot(d) |>
      mark_point(x = id, y = v, data_id = id) |>
      facet_wrap(~p) |>
      transition_states(s, wrap = FALSE) |>
      animate(nframes = 12)
  )
  # State B has no "y" rows, but its keyframe still lays out both panels.
  panels <- lapply(a@scenes, function(sc) sort(unique(reveal_elems(sc)$panel)))
  expect_identical(panels[[2]], panels[[1]])
  expect_identical(panels[[3]], panels[[1]])
  # Every adjacent pair tweens (same layout), and the identity includes the
  # panel: point 3 leaves panel y and enters panel x between A and B.
  pr <- vellum::vl_tween_pairing(a@scenes)
  expect_true(all(pr$paired))
  expect_equal(pr$exited[1], 2L) # points 3 and 4 leave panel y ...
  expect_equal(pr$entered[1], 2L) # ... and enter panel x
  keys <- vellum::vl_scene_display_list(vellum::as_vellum_scene(a@scenes[[
    1
  ]]))$keys
  keys <- keys[!is.na(keys) & nzchar(keys)]
  expect_true(all(grepl("^panel-1-[12]\\|l1\\|", keys)))
  # Mid-transition both copies of point 3 are drawn, fading.
  fr <- vellum:::.tween_frame(a@scenes[[1]], a@scenes[[2]], 0.5)$element_table()
  expect_equal(sum(grepl("\\|l1\\|3$", fr$key)), 2L)
})

test_that("a faceted gapminder-style animation tweens without cuts", {
  skip_if_not_installed("gapminder")
  g <- as.data.frame(gapminder::gapminder)
  g <- g[g$year %in% c(1952, 1957, 1962), ]
  a <- expect_no_warning(
    vplot(g) |>
      mark_point(
        x = gdpPercap,
        y = lifeExp,
        color = continent,
        data_id = country
      ) |>
      facet_wrap(~continent) |>
      transition_time(year) |>
      animate(nframes = 6)
  )
  pr <- vellum::vl_tween_pairing(a@scenes)
  expect_true(all(pr$paired))
  expect_true(all(pr$exited == 0L & pr$entered == 0L))
})

test_that("animate() refuses per-panel scales with a clear message", {
  d <- data.frame(
    s = rep(1:2, each = 4),
    p = rep(c("x", "y"), 4),
    x = 1:8,
    y = 8:1
  )
  for (sc in c("free", "free_x", "free_y")) {
    expect_error(
      vplot(d) |>
        mark_point(x = x, y = y) |>
        facet_wrap(~p, scales = sc) |>
        transition_states(s) |>
        animate(),
      "per-panel scales"
    )
  }
})

test_that("a faceted reveal reveals every panel along `along`", {
  d <- data.frame(
    t = rep(1:10, 2),
    y = c(1:10, 10:1),
    g = rep(c("a", "b"), each = 10)
  )
  a <- vplot(d) |>
    mark_point(x = t, y = y) |>
    facet_wrap(~g) |>
    transition_reveal(t) |>
    animate(nframes = 4)
  npts <- vapply(
    a@scenes,
    function(s) sum(reveal_elems(s)$mark == "point"),
    integer(1)
  )
  expect_equal(npts, 2L * c(1L, 4L, 7L, 10L))
})

test_that("each series of a multi-group reveal leads toward its own next row", {
  # Two flat series in ONE line layer, rows interleaved by `along` (and in the
  # reverse order): the leading point of each must stay on its own level, not
  # aim at the other series' next value (a vertical spike).
  m <- data.frame(
    t = rep(1:10, 2),
    g = rep(c("a", "b"), each = 10),
    y = rep(c(10, 1), each = 10)
  )
  for (d in list(m[order(m$t), ], m[rev(seq_len(nrow(m))), ])) {
    p <- vplot(d) |> mark_line(x = t, y = y, color = g)
    lead <- vellumplot:::.reveal_groups(p@layers[[1]], d)
    expect_equal(lead, d$g)
    r <- vellumplot:::.reveal_rows(d, d$t, 2.9, lead = lead)
    expect_equal(sort(r$t[r$t > 2]), c(2.9, 2.9))
    expect_equal(r$y, ifelse(r$g == "a", 10, 1))
  }
  # An explicit `group` wins; a continuous colour does not split.
  d <- data.frame(t = rep(1:3, 2), y = 1:6, k = rep(c("u", "v"), each = 3))
  p <- vplot(d) |> mark_line(x = t, y = y, group = k, color = y)
  expect_equal(vellumplot:::.reveal_groups(p@layers[[1]], d), d$k)
  # Facet panels split too.
  p <- vplot(d) |> mark_line(x = t, y = y) |> facet_wrap(~k)
  g <- vellumplot:::.reveal_groups(p@layers[[1]], d, p@facet)
  expect_equal(length(unique(g)), 2L)
  # End to end: the animation compiles.
  a <- vplot(m[order(m$t), ]) |>
    mark_line(x = t, y = y, color = g) |>
    transition_reveal(t) |>
    animate(nframes = 6)
  expect_length(a@scenes, 6L)
})

test_that("animate() suggests data_id when row order decides the pairing", {
  d <- data.frame(
    s = c(rep("A", 4), rep("B", 3)),
    g = c("x", "x", "y", "y", "x", "y", "y"),
    x = c(1, 2, 1, 2, 1, 1, 2),
    y = 1:7
  )
  p <- vplot(d) |> mark_point(x = x, y = y, color = g) |> transition_states(s)
  expect_message(animate(p, nframes = 4), class = "vellumplot_anim_row_order")
  # Once per call, however many layers.
  p2 <- p |> mark_text(x = x, y = y, label = g, color = g)
  msgs <- 0L
  withCallingHandlers(
    suppressWarnings(animate(p2, nframes = 4)),
    vellumplot_anim_row_order = function(m) {
      msgs <<- msgs + 1L
      invokeRestart("muffleMessage")
    }
  )
  expect_identical(msgs, 1L)
  # Not with a data_id, not when every group keeps its size, not for lines.
  d$id <- c(1, 2, 3, 4, 1, 3, 4)
  expect_no_message(
    vplot(d) |>
      mark_point(x = x, y = y, color = g, data_id = id) |>
      transition_states(s) |>
      animate(nframes = 4),
    class = "vellumplot_anim_row_order"
  )
  expect_no_message(
    vplot(d[c(1, 3, 5, 6), ]) |>
      mark_point(x = x, y = y, color = g) |>
      transition_states(s) |>
      animate(nframes = 4),
    class = "vellumplot_anim_row_order"
  )
  expect_no_message(
    suppressWarnings(
      vplot(d) |>
        mark_line(x = x, y = y, color = g) |>
        transition_states(s) |>
        animate(nframes = 4)
    ),
    class = "vellumplot_anim_row_order"
  )
})

test_that("the data_id hint fires for ungrouped layers, not one-state groups", {
  # An ungrouped layer's identity group is "", which `tab[""]` never matched:
  # its changing size went unnoticed.
  d <- data.frame(s = c("A", "A", "A", "B", "B"), x = c(1, 2, 3, 1, 2), y = 1:5)
  expect_message(
    vplot(d) |>
      mark_point(x = x, y = y) |>
      transition_states(s) |>
      animate(nframes = 4),
    class = "vellumplot_anim_row_order"
  )
  # Ungrouped and the same size in every state: no hint.
  expect_no_message(
    vplot(d[-3, ]) |>
      mark_point(x = x, y = y) |>
      transition_states(s) |>
      animate(nframes = 4),
    class = "vellumplot_anim_row_order"
  )
  # Each group in only one state (counts 11/0/0, ...): its marks enter and
  # exit, they never pair by row order, so no hint.
  expect_no_message(
    vplot(mtcars) |>
      mark_point(x = wt, y = mpg, color = factor(cyl)) |>
      transition_states(cyl) |>
      animate(nframes = 6),
    class = "vellumplot_anim_row_order"
  )
  # A group present in two states with different sizes still hints, even when
  # it is absent from a third.
  d3 <- data.frame(
    s = c("A", "A", "B", "C", "C", "C"),
    g = c("x", "x", "x", "y", "y", "y"),
    x = c(1, 2, 1, 1, 2, 3),
    y = 1:6
  )
  expect_message(
    vplot(d3) |>
      mark_point(x = x, y = y, color = g) |>
      transition_states(s) |>
      animate(nframes = 6),
    class = "vellumplot_anim_row_order"
  )
  # Only consecutive states pair: a group drawn in A (3 rows) and C (1 row)
  # but not B never pairs A with C, unless the animation wraps C -> A.
  d4 <- data.frame(
    s = c("A", "A", "A", "B", "B", "C"),
    g = c("x", "x", "x", "y", "y", "x"),
    x = c(1, 2, 3, 1, 2, 1),
    y = 1:6
  )
  p4 <- vplot(d4) |> mark_point(x = x, y = y, color = g)
  expect_no_message(
    p4 |> transition_states(s, wrap = FALSE) |> animate(nframes = 6),
    class = "vellumplot_anim_row_order"
  )
  expect_message(
    p4 |> transition_states(s, wrap = TRUE) |> animate(nframes = 6),
    class = "vellumplot_anim_row_order"
  )
  cnt <- list(l1 = list(A = c(x = 3), B = c(y = 2), C = c(x = 1)))
  expect_false(vellumplot:::.inform_row_order(cnt, c("A", "B", "C")))
  expect_true(suppressMessages(
    vellumplot:::.inform_row_order(cnt, c("A", "B", "C"), wrap = TRUE)
  ))
  # Unit check: a group absent from the other states never counts.
  counts <- list(l1 = list(A = c(a = 3), B = c(b = 2)))
  expect_false(vellumplot:::.inform_row_order(counts))
  expect_true(suppressMessages(
    vellumplot:::.inform_row_order(list(
      l1 = list(A = c(3), B = c(2)) |>
        lapply(function(v) stats::setNames(v, ""))
    ))
  ))
})

test_that("density shapes are one mark per group, so no row-order hint", {
  # A violin or ridge is one outline per group: its rows never pair up by
  # order, so groups that change size between states are no reason to suggest
  # a data_id.
  set.seed(1)
  d <- data.frame(
    s = rep(c("A", "B"), c(60, 90)),
    g = c(rep(c("x", "y"), c(20, 40)), rep(c("x", "y"), c(50, 40))),
    v = rnorm(150)
  )
  expect_no_message(
    quiet_ridges(
      vplot(d) |>
        mark_ridgeline(x = v, y = g) |>
        transition_states(s) |>
        animate(nframes = 4)
    ),
    class = "vellumplot_anim_row_order"
  )
  expect_no_message(
    vplot(d) |>
      mark_violin(x = g, y = v) |>
      transition_states(s) |>
      animate(nframes = 4),
    class = "vellumplot_anim_row_order"
  )
})

test_that("start_pause, end_pause and rewind hold and reverse frames", {
  d <- data.frame(
    t = rep(1:3, each = 2),
    g = rep(c("a", "b"), 3),
    v = c(1, 3, 2, 1, 3, 2)
  )
  p <- vplot(d, width = 2, height = 1.5, dpi = 40) |>
    mark_bar(x = g, y = v, fill = g) |>
    transition_states(t, wrap = FALSE)
  a <- animate(p, nframes = 20, start_pause = 3, end_pause = 5)
  s <- vellumplot:::.anim_frame_schedule(a)
  expect_length(s$seg, 20L)
  expect_identical(vellumplot:::.anim_total_frames(a), 20)
  # The first three frames are the first keyframe; the last five the final one.
  expect_true(all(s$seg[1:4] == 1L & s$frac[1:4] == 0))
  expect_true(all(s$seg[16:20] == 2L & s$frac[16:20] == 1))
  # The movement in between is the 12-frame schedule.
  core <- vellumplot:::.anim_schedule(
    3,
    12,
    "linear",
    a@seg_weights,
    a@state_length,
    FALSE
  )
  expect_equal(s$frac[4:15], core$frac)
  # Rewind: forwards, then the same frames backwards.
  r <- animate(p, nframes = 20, end_pause = 2, rewind = TRUE)
  sr <- vellumplot:::.anim_frame_schedule(r)
  expect_length(sr$seg, 20L)
  expect_identical(sr$frac, rev(sr$frac))
  expect_identical(sr$seg, rev(sr$seg))
  # Without pauses nothing changes.
  a0 <- animate(p, nframes = 12)
  expect_equal(vellumplot:::.anim_frame_schedule(a0)$frac, core$frac)
  # Too few frames left, or bad values.
  expect_error(animate(p, nframes = 5, end_pause = 4), "too few frames")
  expect_error(animate(p, nframes = 10, start_pause = -1), "non-negative")
  expect_error(animate(p, nframes = 10, rewind = NA), "rewind")
  # The files carry every frame: an animated SVG has one frame group each.
  f <- withr::local_tempfile(fileext = ".svg")
  anim_save(f, a)
  svg <- paste(readLines(f, warn = FALSE), collapse = "")
  expect_identical(lengths(regmatches(svg, gregexpr("-vf[ \"]", svg))), 20L)
  # A reveal pauses too.
  rv <- vplot(data.frame(t = 1:5, y = 1:5)) |>
    mark_line(x = t, y = y) |>
    transition_reveal(t) |>
    animate(nframes = 10, end_pause = 4)
  expect_length(rv@scenes, 6L)
  expect_length(vellumplot:::.anim_frame_schedule(rv)$seg, 10L)
})

test_that("anim_frame() saves the animation's own frame as a still", {
  skip_if_not_installed("png")
  d <- data.frame(
    t = rep(1:3, each = 2),
    g = rep(c("a", "b"), 3),
    v = c(1, 3, 2, 1, 3, 2)
  )
  a <- vplot(d, width = 2, height = 1.5, dpi = 40) |>
    mark_bar(x = g, y = v, fill = g) |>
    labs(title = "{closest_state}") |>
    transition_states(t, wrap = FALSE) |>
    animate(nframes = 9)
  dir <- withr::local_tempdir()
  vellumplot:::.anim_render(a, dir, "frames")
  frames <- sort(list.files(dir, full.names = TRUE))
  one <- function(...) {
    f <- withr::local_tempfile(fileext = ".png", .local_envir = parent.frame())
    anim_frame(f, a, ...)
    png::readPNG(f)
  }
  expect_equal(one(frame = 4), png::readPNG(frames[[4]]))
  # The default is the final frame of a non-looping animation.
  expect_equal(one(), png::readPNG(frames[[9]]))
  sv <- withr::local_tempfile(fileext = ".svg")
  anim_frame(sv, a, frame = 1)
  expect_match(paste(readLines(sv, warn = FALSE), collapse = ""), ">1<")
  expect_error(anim_frame(sv, a, frame = 10), "1:9")
  expect_error(anim_frame("x.gif", a), "cannot write")
  # A looping animation defaults to its first frame.
  w <- vplot(d, width = 2, height = 1.5, dpi = 40) |>
    mark_bar(x = g, y = v, fill = g) |>
    transition_states(t) |>
    animate(nframes = 6)
  dir2 <- withr::local_tempdir()
  vellumplot:::.anim_render(w, dir2, "frames")
  f <- withr::local_tempfile(fileext = ".png")
  anim_frame(f, w)
  expect_equal(
    png::readPNG(f),
    png::readPNG(sort(list.files(dir2, full.names = TRUE))[[1]])
  )
})

test_that("mark_text() labels can use frame variables", {
  d <- data.frame(
    year = rep(c(2000, 2010), each = 2),
    g = c("a", "b", "a", "b"),
    v = c(1, 2, 3, 4)
  )
  a <- vplot(d, width = 3, height = 2, dpi = 40) |>
    mark_point(x = g, y = v, data_id = g) |>
    mark_text(
      data = data.frame(x = "a", y = 3.5),
      x = x,
      y = y,
      label = "yr {round(frame_time)}"
    ) |>
    transition_time(year) |>
    animate(nframes = 11)
  svg_of <- function(i) {
    f <- withr::local_tempfile(fileext = ".svg", .local_envir = parent.frame())
    anim_frame(f, a, frame = i)
    paste(readLines(f, warn = FALSE), collapse = "")
  }
  # Each keyframe is compiled with its own value, every frame shows its own.
  expect_match(svg_of(1), "yr 2000")
  expect_match(svg_of(6), "yr 2005")
  expect_match(svg_of(11), "yr 2010")
  # The literal is untouched outside an animation, and `{{` escapes.
  st <- vplot(d) |> mark_text(x = g, y = v, label = "{{x}} {frame}")
  expect_no_error(vellum::as_vellum_scene(st))
  expect_true(all(vellumplot:::.is_frame_template(c("{a}", "x {b} y"))))
  expect_false(any(vellumplot:::.is_frame_template(c("{{a}}", "plain", NA))))
})

test_that("animate() gives each stat warning once per animation", {
  mt <- transform(mtcars, nm = rownames(mtcars))
  hist <- vplot(mt) |> mark_histogram(x = mpg, data_id = nm, bins = 5)
  dropped <- function(w) sum(grepl("drops `data_id`", w, fixed = TRUE))
  # a static compile warns once, and so does every animation of it
  expect_equal(dropped(collect_warnings(plot_svg(hist))), 1L)
  expect_equal(
    dropped(collect_warnings(animate(
      hist |> transition_states(cyl),
      nframes = 6
    ))),
    1L
  )
  expect_equal(
    dropped(collect_warnings(animate(
      hist |> transition_reveal(mpg),
      nframes = 6
    ))),
    1L
  )
  # a warning one state raises and another does not still comes through, once
  d <- data.frame(
    x = c(1, 1, 2, 2, 3, 3),
    y = 1:6,
    g = c("a", "a", "b", "b", "a", "a"),
    s = rep(1:3, each = 2)
  )
  w <- collect_warnings(animate(
    vplot(d) |>
      mark_smooth(x = x, y = y, color = g, method = "lm", formula = y ~ x) |>
      transition_states(s),
    nframes = 6
  ))
  expect_equal(sum(grepl("Skipping a:", w, fixed = TRUE)), 1L)
  expect_equal(sum(grepl("Skipping b:", w, fixed = TRUE)), 1L)
})

test_that("animate() settles an auto smooth once over every state", {
  skip_if_not_installed("mgcv")
  set.seed(1)
  d <- data.frame(x = runif(1250), s = rep(c("A", "B"), c(1200, 50)))
  d$y <- sin(6 * d$x) + rnorm(1250, sd = 0.2)
  msgs <- collect_messages(
    animate(
      vplot(d) |> mark_smooth(x = x, y = y) |> transition_states(s),
      nframes = 4
    ),
    "vellumplot_smooth_method"
  )
  # the largest group, over the states, has 1200 rows: gam for both states,
  # said once
  expect_length(msgs, 1L)
  expect_match(msgs, "method = 'gam'", fixed = TRUE)
})

test_that("animate() draws a ridgeline with one joint bandwidth over every state", {
  set.seed(3)
  d <- data.frame(
    s = rep(c("A", "B"), c(100, 100)),
    g = rep(c("x", "y", "x", "y"), each = 50),
    v = c(rnorm(100, sd = 0.2), rnorm(100, sd = 3))
  )
  cells <- split(d$v, list(d$s, d$g))
  bw <- mean(vapply(cells, stats::bw.nrd0, numeric(1)))
  bws <- numeric()
  local_mocked_bindings(
    .density_of = function(v, adjust, trim = FALSE, bw = "nrd0", ...) {
      bws <<- c(bws, bw)
      stats::density(v, bw = bw)
    }
  )
  msgs <- collect_messages(
    animate(
      vplot(d) |> mark_ridgeline(x = v, y = g) |> transition_states(s),
      nframes = 4
    ),
    "vellumplot_ridge_bandwidth"
  )
  # both states' ridges, with the mean bandwidth of all four, said once
  expect_equal(unique(bws), bw)
  expect_identical(msgs, paste0("Picking joint bandwidth of ", signif(bw, 3)))
})

test_that("animate() picks one ridgeline bandwidth per facet panel over every state", {
  d <- iris
  d$s <- rep(1:2, 75)
  # per panel, the mean bandwidth of its ridges in both states
  per_panel <- vapply(
    split(d, d$Species),
    function(x) mean(tapply(x$Sepal.Length, x$s, stats::bw.nrd0)),
    numeric(1)
  )
  want <- paste0("Picking joint bandwidth of ", signif(per_panel, 3))
  p <- vplot(d) |>
    mark_ridgeline(x = Sepal.Length, y = Species) |>
    facet_wrap(~Species)
  bws <- numeric()
  local_mocked_bindings(
    .density_of = function(v, adjust, trim = FALSE, bw = "nrd0", ...) {
      bws <<- c(bws, bw)
      stats::density(v, bw = bw)
    }
  )
  msgs <- collect_messages(
    animate(p |> transition_states(s), nframes = 2),
    "vellumplot_ridge_bandwidth"
  )
  expect_identical(msgs, unname(want))
  expect_setequal(unique(bws), unname(per_panel))
  # a reveal settles them over the whole data, as the static plot picks them
  msgs <- collect_messages(
    animate(p |> transition_reveal(s), nframes = 2),
    "vellumplot_ridge_bandwidth"
  )
  static <- tapply(d$Sepal.Length, d$Species, stats::bw.nrd0)
  expect_identical(
    msgs,
    unname(paste0("Picking joint bandwidth of ", signif(static, 3)))
  )
})

test_that("animate() gives the missing-rows warning once per layer", {
  removed <- function(expr) {
    suppressWarnings(
      collect_warnings(expr, "vellumplot_missing_rows"),
      classes = "vellumplot_anim_cut"
    )
  }
  msg <- function(n, i, mark) {
    sprintf(
      "Removed %d row%s containing missing values or values outside the scale range (layer %d, `mark_%s()`).",
      n,
      if (n == 1L) "" else "s",
      i,
      mark
    )
  }
  # Two missing positions and a missing size, over both states.
  df <- data.frame(
    x = c(1, NA, 3, 4, NA, 6),
    y = 1:6,
    s = c(1, 2, NA, 4, 5, 6),
    st = rep(c("a", "b"), each = 3)
  )
  p <- vplot(df) |>
    mark_point(x = x, y = y, size = s) |>
    mark_text(x = x, y = y, label = "a", size = s)
  # A static compile warns once per layer ...
  expect_identical(
    removed(vellum::as_vellum_scene(p)),
    c(msg(3L, 1L, "point"), msg(3L, 2L, "text"))
  )
  # ... and so does the animation, its keyframes' counts added up: the scale
  # pooling pass no longer repeats them.
  expect_identical(
    removed(animate(p |> transition_states(st), nframes = 6)),
    c(msg(3L, 1L, "point"), msg(3L, 2L, "text"))
  )
  # Rows dropped in one keyframe only are still reported.
  b_only <- df
  b_only$x <- c(1, 2, 3, 4, NA, 6)
  b_only$s <- 1
  expect_identical(
    removed(muffle_row_order(animate(
      vplot(b_only) |> mark_point(x = x, y = y) |> transition_states(st),
      nframes = 6
    ))),
    msg(1L, 1L, "point")
  )
  # A layer drawn whole in every keyframe (its own data has no state column)
  # counts its rows once, not once per keyframe.
  ann <- data.frame(x = c(1, NA), y = c(2, 3))
  q <- vplot(df) |>
    mark_point(x = y, y = y) |>
    mark_point(data = ann, x = x, y = y) |>
    transition_states(st)
  expect_identical(removed(animate(q, nframes = 6)), msg(1L, 2L, "point"))
  # A reveal accumulates rows: a dropped row counts once, not once per frame.
  r <- vplot(df) |> mark_point(x = y, y = y, size = s) |> transition_reveal(y)
  expect_identical(removed(animate(r, nframes = 6)), msg(1L, 1L, "point"))
  # A row whose `along` value is missing is in no frame; it is still reported,
  # as the static plot reports it.
  rx <- vplot(df) |> mark_point(x = x, y = y)
  expect_identical(removed(vellum::as_vellum_scene(rx)), msg(2L, 1L, "point"))
  expect_identical(
    removed(animate(rx |> transition_reveal(x), nframes = 6)),
    msg(2L, 1L, "point")
  )
  # So is a row whose state is missing, in no keyframe of a transition.
  na_state <- df
  na_state$st[2] <- NA
  ns <- vplot(na_state) |> mark_point(x = x, y = y, size = s)
  expect_identical(removed(vellum::as_vellum_scene(ns)), msg(3L, 1L, "point"))
  na_state$x[2] <- 2
  expect_identical(
    removed(animate(
      vplot(na_state) |>
        mark_point(x = x, y = y, size = s) |>
        transition_states(st),
      nframes = 6
    )),
    msg(3L, 1L, "point")
  )
})

# Final keyframe of a reveal animation --------------------------------------
test_that("a non-wrapping reveal animation reaches its final keyframe", {
  sched <- vellumplot:::.anim_schedule(
    k = 4,
    nframes = 10,
    easing = "linear",
    seg_weights = rep(1, 3),
    state_length = 0,
    wrap = FALSE
  )
  # last frame lands on the final keyframe (seg K-1 at fraction 1)
  expect_equal(sched$seg[10], 3)
  expect_equal(sched$frac[10], 1)
})

test_that("a wrapping animation still stops short of duplicating the start", {
  sched <- vellumplot:::.anim_schedule(
    k = 4,
    nframes = 10,
    easing = "linear",
    seg_weights = rep(1, 4),
    state_length = 0,
    wrap = TRUE
  )
  expect_lt(sched$frac[10], 1)
})

test_that("transition_time drops NA-time rows from every keyframe", {
  d <- data.frame(x = c(1, 2, 3, 4), y = c(1, 2, 3, 4), t = c(1, 2, 3, NA))
  d2 <- d[is.finite(d$t), ]
  p <- vplot(d) |> mark_point(x = x, y = y) |> transition_time(t)
  p2 <- vplot(d2) |> mark_point(x = x, y = y) |> transition_time(t)
  # the NA-time row is dropped with the usual missing-values warning
  expect_warning(a <- animate(p, nframes = 6), "Removed 1 row")
  a2 <- animate(p2, nframes = 6)
  # Same states, and identical per-keyframe element counts: the NA-time row must
  # not be injected as an all-NA point into any frame.
  expect_equal(a@states, a2@states)
  n1 <- vapply(
    a@scenes,
    function(s) nrow(vellum::vl_scene_model(s)$elements),
    integer(1)
  )
  n2 <- vapply(
    a2@scenes,
    function(s) nrow(vellum::vl_scene_model(s)$elements),
    integer(1)
  )
  expect_equal(n1, n2)
})

test_that("a templated label keeps its own colour and size in every frame", {
  d <- data.frame(
    s = rep(c("A", "B"), each = 2),
    id = rep(1:2, 2),
    v = c(1, 2, 2, 1),
    g = rep(c("u", "w"), 2),
    z = rep(c(4, 8), 2)
  )
  a <- suppressWarnings(
    vplot(d) |>
      mark_text(
        x = id,
        y = v,
        label = "{closest_state}",
        color = g,
        size = z,
        data_id = id
      ) |>
      transition_states(s, wrap = FALSE) |>
      animate(nframes = 4)
  )
  recs <- a@frame_text$labels[[1]]
  expect_length(recs, 2L)
  gps <- lapply(recs, `[[`, "gp")
  expect_false(identical(gps[[1]]@col, gps[[2]]@col))
  expect_false(identical(gps[[1]]@fontsize, gps[[2]]@fontsize))
})

test_that("a limits function censors every state by the range of all the data", {
  lf <- function(r) c(r[1] + 2, r[2])
  # the same rows as the static plot: 2 below 12.4 before the stat, then 6
  # below the limits of the points left
  for (a in list(
    vplot(mtcars) |>
      mark_point(x = wt, y = mpg, data_id = rownames(mtcars)) |>
      transition_states(cyl),
    vplot(mtcars) |> mark_point(x = wt, y = mpg) |> transition_reveal(wt)
  )) {
    w <- character()
    withCallingHandlers(
      animate(scale_y_continuous(a, limits = lf)),
      warning = function(x) {
        w <<- c(w, conditionMessage(x))
        invokeRestart("muffleWarning")
      },
      message = function(m) invokeRestart("muffleMessage")
    )
    expect_match(w, "Removed 2 rows", all = FALSE)
    expect_match(w, "Removed 6 rows .*after the stat", all = FALSE)
  }
})

test_that("a limits function of an animation is called only for the range of all the data", {
  d <- data.frame(
    x = c(1, 2, 3, 10, 12, 13),
    y = 1:6,
    s = rep(c("a", "b", "c"), 2)
  )
  seen <- list()
  lf <- function(r) {
    seen[[length(seen) + 1L]] <<- r
    c(0, 20)
  }
  vplot(d) |>
    mark_point(x = x, y = y, data_id = y) |>
    scale_x_continuous(limits = lf) |>
    transition_states(s) |>
    animate(nframes = 4)
  expect_gte(length(seen), 1L)
  for (r in seen) {
    expect_equal(r, c(1, 13))
  }
})

test_that("an animation with a limits function keeps stacked bars past the pre-stat range", {
  d <- data.frame(
    x = rep(1:2, each = 3),
    y = c(1, 2, 3, 2, 3, 5),
    g = rep(c("a", "b", "c"), 2),
    s = rep(c("p", "q"), each = 3)
  )
  seen <- list()
  lf <- function(r) {
    seen[[length(seen) + 1L]] <<- r
    r
  }
  expect_no_warning(
    vplot(d) |>
      mark_bar(x = x, y = y, fill = g, data_id = g) |>
      scale_y_continuous(limits = lf) |>
      transition_states(s) |>
      animate(nframes = 4)
  )
  # only the ranges of all the data: before the stat (1 to 5) and after the
  # stack (0 to 10), never one state's (1 to 3, or stacked to 6)
  for (r in seen) {
    expect_true(isTRUE(all.equal(r, c(1, 5))) || isTRUE(all.equal(r, c(0, 10))))
  }
})

test_that("a box keeps its animation identity when an after_stat() colour changes", {
  d <- data.frame(g = rep(c("a", "b"), each = 6), y = c(1:5, 40, 1:6))
  L <- resolve1(
    vplot(d) |> mark_boxplot(x = g, y = y, color = after_stat(outlier))
  )
  plain <- resolve1(vplot(d) |> mark_boxplot(x = g, y = y))
  aes <- c("color", "fill")
  # the outlier row stays in its box's series, as without the colour
  expect_identical(.anim_group(L, aes), .anim_group(plain, aes))
})

test_that("the keyframes of one animate() call share one text-metric memo", {
  real <- .compile_plot
  memos <- list()
  local_mocked_bindings(
    .compile_plot = function(spec, frozen_scales = NULL, ctx = .compile_ctx()) {
      memos[[length(memos) + 1L]] <<- .ctx_memo(ctx)
      real(spec, frozen_scales = frozen_scales, ctx = ctx)
    }
  )
  p <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
  suppressMessages(animate(p |> transition_states(cyl), nframes = 6))
  expect_length(memos, 3L)
  expect_true(is.environment(memos[[1]]))
  expect_true(all(vapply(memos, identical, NA, memos[[1]])))
  # the axis and title labels measured in the first keyframe are reused
  expect_gt(length(ls(memos[[1]], all.names = TRUE)), 0L)
  first <- memos[[1]]
  memos <- list()
  suppressMessages(animate(p |> transition_reveal(wt), nframes = 3))
  expect_length(memos, 3L)
  expect_true(all(vapply(memos, identical, NA, memos[[1]])))
  # a new call opens a new memo
  expect_false(identical(memos[[1]], first))
})

test_that("keyframes drawn with a shared text-metric memo are byte-identical", {
  set.seed(1)
  df <- data.frame(
    year = rep(2000:2003, each = 12),
    who = rep(paste("Country", 1:12), 4),
    x = exp(rnorm(48, 9)),
    y = rnorm(48, 65, 8),
    region = rep(c("North", "South", "East"), 16)
  )
  p <- vplot(df) |>
    mark_point(x = x, y = y, color = region) |>
    mark_text(x = x, y = y, label = who) |>
    facet_wrap(~region) |>
    labs(title = "Year {closest_state}") |>
    transition_states(year)
  svgs <- function(a) vapply(a@scenes, vellum::vl_scene_svg, "")
  shared <- svgs(suppressMessages(animate(p, nframes = 8)))
  real <- .compile_plot
  local_mocked_bindings(
    .compile_plot = function(spec, frozen_scales = NULL, ctx = .compile_ctx()) {
      ctx$text$memo <- new.env(parent = emptyenv())
      real(spec, frozen_scales = frozen_scales, ctx = ctx)
    }
  )
  expect_identical(svgs(suppressMessages(animate(p, nframes = 8))), shared)
})
