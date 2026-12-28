# Phase A: the spec serializer (as_spec / from_spec / JSON bridge).

# The encoding-level part of a spec (everything but the data payload, whose hash
# is sensitive to trivial type/rowname differences on reconstruction).
enc_part <- function(spec) spec[setdiff(names(spec), "data")]

test_that("a basic plot round-trips structurally (idempotent IR)", {
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, color = cyl, size = 3) |>
    labs(title = "T", x = "Weight")
  s1 <- as_spec(p)
  p2 <- from_spec(s1)
  s2 <- as_spec(p2)
  expect_identical(enc_part(s1), enc_part(s2))
})

test_that("reconstructed plot compiles to a scene", {
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg) |>
    mark_smooth(x = wt, y = mpg)
  p2 <- from_spec(as_spec(p))
  expect_no_error(quiet_smooth(vellum::as_vellum_scene(p2)))
})

test_that("layers preserve mark, stat, params, position, encoding", {
  p <- vplot(mtcars) |>
    mark_histogram(x = mpg, bins = 20L) |>
    mark_bar(x = gear, position = "dodge")
  s <- as_spec(p)
  expect_identical(s$layers[[1]]$mark, "bar")
  expect_identical(s$layers[[1]]$stat, "bin")
  # `bins` is tagged in the IR so its integer type survives JSON (see the
  # integer stat param test below); the guarantee is that the round-trip
  # restores it.
  expect_identical(from_spec(s)@layers[[1]]@stat_params$bins, 20L)
  expect_identical(s$layers[[2]]$position, "dodge")
  expect_identical(names(s$layers[[1]]$encoding), "x")
  expect_identical(s$layers[[1]]$encoding$x$field, "mpg")
})

test_that("expression channels and after_stat round-trip", {
  p <- vplot(mtcars) |> mark_point(x = log(wt), y = mpg, color = factor(cyl))
  s <- as_spec(p)
  expect_identical(s$layers[[1]]$encoding$x$expr, "log(wt)")
  expect_identical(s$layers[[1]]$encoding$color$expr, "factor(cyl)")
  expect_null(s$layers[[1]]$encoding$x$field)
  p2 <- from_spec(s)
  expect_identical(as_spec(p2)$layers[[1]]$encoding$color$expr, "factor(cyl)")
})

test_that("scales round-trip (continuous, manual, gradient2)", {
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, color = hp) |>
    scale_x_continuous(trans = "log10", limits = c(1, 6)) |>
    scale_color_gradient2(midpoint = 100)
  s1 <- as_spec(p)
  s2 <- as_spec(from_spec(s1))
  expect_identical(enc_part(s1)$scales, enc_part(s2)$scales)
  xsc <- Filter(function(sc) sc$aesthetic == "x", s1$scales)[[1]]
  expect_identical(xsc$trans, "log10")
})

test_that("scale_radius() round-trips through JSON and stays linear", {
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, size = hp) |>
    scale_radius(range = c(1, 4))
  back <- spec_from_json(spec_to_json(p))
  expect_identical(back@scales[[1]]@type, "radius")
  expect_equal(
    train_scales(back)$size$map(mtcars$hp),
    train_scales(p)$size$map(mtcars$hp)
  )
})

test_that("coord and facet round-trip", {
  p <- cars_pts() |>
    coord_flip() |>
    facet_wrap(~cyl, ncol = 2L)
  s1 <- as_spec(p)
  s2 <- as_spec(from_spec(s1))
  expect_identical(s1$coord$kind, "flip")
  expect_identical(s1$facet$type, "wrap")
  expect_identical(unlist(s1$facet$cols), "cyl")
  expect_identical(s1$facet, s2$facet)
})

test_that("a facet column written without backticks reads as that column", {
  skip_if_not_installed("jsonlite")
  d <- data.frame(
    x = 1:4,
    y = 1:4,
    `a-b` = c("p", "q", "p", "q"),
    a = 5,
    b = 1,
    check.names = FALSE
  )
  p <- vplot(d) |> mark_point(x = x, y = y) |> facet_wrap(vars(`a-b`))
  json <- spec_to_json(p)
  expect_match(json, "`a-b`", fixed = TRUE)
  # a spec written before non-syntactic columns were backticked holds the
  # bare name, which parses as `a - b`: the column wins
  old <- sub("`a-b`", "a-b", json, fixed = TRUE)
  for (trusted in c(FALSE, TRUE)) {
    back <- spec_from_json(old, trusted = trusted)
    expect_identical(
      rlang::quo_get_expr(back@facet@cols[[1]]),
      as.symbol("a-b")
    )
  }
  # an expression over columns that names no column stays an expression
  ir <- as_spec(p)
  ir$facet$cols <- list("a - b")
  expect_identical(
    rlang::quo_get_expr(from_spec(ir)@facet@cols[[1]]),
    quote(a - b)
  )
  # and a name that is neither code nor a column is refused, untrusted
  ir$facet$cols <- list("not a column")
  err <- expect_error(from_spec(ir), class = "vellumplot_unsafe_spec")
  expect_identical(err$field, "facet$cols[[1]]")
})

test_that("a facet_grid() space round-trips, and fixed is left out", {
  p <- cars_pts()
  free <- as_spec(p |> facet_grid(am ~ cyl, scales = "free", space = "free_x"))
  expect_identical(free$facet$space, "free_x")
  expect_identical(from_spec(free)@facet@space, "free_x")
  expect_null(as_spec(p |> facet_grid(am ~ cyl))$facet$space)
  expect_identical(
    from_spec(as_spec(p |> facet_grid(am ~ cyl)))@facet@space,
    "fixed"
  )
})

test_that("theme round-trips by preset name plus settings", {
  p <- cars_pts() |>
    theme_minimal() |>
    theme(legend.position = "bottom")
  s <- as_spec(p)
  expect_identical(s$theme$preset, "minimal")
  expect_identical(s$theme$settings$legend.position, "bottom")
  p2 <- from_spec(s)
  expect_identical(as_spec(p2)$theme$preset, "minimal")
})

test_that("relative tick lengths round-trip through a spec and its JSON", {
  skip_if_not_installed("jsonlite")
  p <- cars_pts() |>
    theme_minimal() |>
    theme(axis.ticks.length.x = 3, axis.minor.ticks.length.x.top = rel(0.5))
  for (q in list(from_spec(as_spec(p)), spec_from_json(spec_to_json(p)))) {
    th <- q@theme
    expect_equal(th[["axis.ticks.length.x"]], 3)
    expect_identical(th[["axis.minor.ticks.length.x.top"]], rel(0.5))
  }
})

test_that("JSON round-trip is idempotent", {
  skip_if_not_installed("jsonlite")
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, color = cyl) |>
    facet_wrap(~gear)
  json <- spec_to_json(p)
  expect_type(json, "character")
  p2 <- spec_from_json(json)
  expect_identical(enc_part(as_spec(p)), enc_part(as_spec(p2)))
})

test_that("small data inlines and rebuilds; typed columns survive", {
  df <- data.frame(
    d = as.Date("2020-01-01") + 0:4,
    g = factor(c("a", "b", "a", "b", "a"), levels = c("b", "a")),
    v = 1:5
  )
  p <- vplot(df) |> mark_point(x = d, y = v, color = g)
  s <- as_spec(p)
  expect_false(is.null(s$data$values))
  p2 <- from_spec(s)
  expect_s3_class(p2@data$d, "Date")
  expect_identical(levels(p2@data$g), c("b", "a"))
  expect_identical(p2@data$v, 1:5)
})

test_that("large data stores by reference and needs from_spec(data=)", {
  df <- data.frame(x = 1:3000, y = rnorm(3000))
  p <- vplot(df) |> mark_point(x = x, y = y)
  s <- as_spec(p)
  expect_null(s$data[["values"]])
  expect_true(nzchar(s$data$hash))
  expect_error(from_spec(s), class = "vellumplot_missing_data")
  p2 <- from_spec(s, data = df)
  expect_identical(nrow(p2@data), 3000L)
})

test_that("unserializable pieces are refused with a classed error, not dropped", {
  # a secondary axis whose transform is an R function
  p_sec <- cars_pts() |>
    scale_y_continuous(sec.axis = sec_axis(function(x) x * 2))
  expect_error(as_spec(p_sec), class = "vellumplot_unserializable")

  # a layer's own data too large to write inline
  big <- data.frame(x = seq_len(3000), y = seq_len(3000))
  p_dat <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg) |>
    mark_point(x = x, y = y, data = big)
  expect_error(as_spec(p_dat), class = "vellumplot_unserializable")
})

test_that("secondary axes and their guides round-trip through JSON", {
  skip_if_not_installed("jsonlite")
  df <- data.frame(x = c(0.5, 2, 4.5, 9), y = c(1, 10, 100, 1000))
  base <- vplot(df) |> mark_point(x = x, y = y)
  plots <- list(
    base |>
      scale_x_continuous(
        sec.axis = sec_axis(~ . * 1.8 + 32, name = "F", breaks = c(40, 45))
      ),
    base |>
      scale_y_continuous(
        trans = "log10",
        sec.axis = sec_axis(
          scales::transform_log10(),
          breaks = c(1, 2),
          labels = c("one", "two")
        )
      ),
    base |>
      scale_x_continuous(
        guide = guide_axis(minor.ticks = TRUE),
        sec.axis = dup_axis(labels = waiver(), guide = guide_axis(angle = 45))
      ),
    base |>
      scale_y_continuous(sec.axis = dup_axis(breaks = NULL)),
    # a secondary axis asked for by its guide alone
    base |> guides(x.sec = guide_axis(n.dodge = 2), y.sec = "none"),
    # dup_axis() titled after the primary (derive())
    base |> scale_y_continuous(name = "why", sec.axis = dup_axis()),
    # a discrete axis's secondary breaks are levels
    vplot(data.frame(g = c("a", "b", "c"), y = 1:3)) |>
      mark_point(x = g, y = y) |>
      scale_x_discrete(sec.axis = dup_axis(breaks = c("a", "c"))),
    # a date axis's secondary breaks are dates
    vplot(data.frame(d = as.Date(c("2020-01-01", "2020-12-31")), y = 1:2)) |>
      mark_point(x = d, y = y) |>
      scale_x_date(
        sec.axis = sec_axis(~ . + 365, breaks = as.Date("2021-07-01"))
      )
  )
  for (p in plots) {
    for (trusted in c(TRUE, FALSE)) {
      json <- spec_to_json(p)
      back <- spec_from_json(json, trusted = trusted)
      expect_identical(spec_to_json(back), json)
      b0 <- build_panels(p)$scales
      b1 <- build_panels(back)$scales
      for (a in c("x", "y")) {
        expect_equal(b1[[a]]$sec$breaks, b0[[a]]$sec$breaks)
        expect_identical(b1[[a]]$sec$labels, b0[[a]]$sec$labels)
        expect_identical(b1[[a]]$sec$name, b0[[a]]$sec$name)
        expect_identical(
          b1[[a]]$sec$axis_guide$kind,
          b0[[a]]$sec$axis_guide$kind
        )
      }
    }
  }
})

test_that("a secondary axis that cannot travel with the spec is refused with a note", {
  k <- 2
  free <- cars_pts() |> scale_y_continuous(sec.axis = sec_axis(~ . * k))
  expect_error(as_spec(free), "`k`", class = "vellumplot_unserializable")
  fun <- cars_pts() |> scale_y_continuous(sec.axis = sec_axis(sqrt))
  expect_error(as_spec(fun), "formula", class = "vellumplot_unserializable")
  # a parametrised transform its name does not rebuild
  pl <- cars_pts() |>
    scale_y_continuous(
      sec.axis = sec_axis(scales::transform_pseudo_log(sigma = 3))
    )
  expect_error(as_spec(pl), class = "vellumplot_unserializable")
  lab <- cars_pts() |>
    scale_y_continuous(sec.axis = sec_axis(~ . * 2, labels = function(b) b))
  expect_error(as_spec(lab), "labels", class = "vellumplot_unserializable")
})

test_that("an untrusted spec's secondary-axis transform is checked against the allowlist", {
  skip_if_not_installed("jsonlite")
  spec <- as_spec(
    cars_pts() |> scale_y_continuous(sec.axis = sec_axis(~ . * 2))
  )
  spec$scales[[1]]$sec_axis$transform$formula <- "~ system('true')"
  expect_error(
    from_spec(spec, trusted = FALSE),
    class = "vellumplot_unsafe_spec"
  )
  spec$scales[[1]]$sec_axis$transform <- list(trans = "no_such_transform")
  expect_error(
    from_spec(spec, trusted = FALSE),
    class = "vellumplot_unsafe_spec"
  )
  # a transform name resolves only from scales, not from a function of the
  # global environment
  ran <- FALSE
  assign(
    "transform_evil",
    function() {
      ran <<- TRUE
      scales::transform_identity()
    },
    envir = globalenv()
  )
  withr::defer(rm("transform_evil", envir = globalenv()))
  spec$scales[[1]]$sec_axis$transform <- list(trans = "evil")
  expect_error(
    from_spec(spec, trusted = FALSE),
    "not a known transform",
    class = "vellumplot_unsafe_spec"
  )
  expect_false(ran)
  # labels that are not strings
  spec$scales[[1]]$sec_axis$transform <- list(formula = "~. * 2")
  spec$scales[[1]]$sec_axis$labels <- list(a = list(1))
  expect_error(
    from_spec(spec, trusted = FALSE),
    class = "vellumplot_unsafe_spec"
  )
  expect_error(from_spec(spec, trusted = TRUE), class = "vellumplot_bad_spec")
})

test_that("effects round-trip", {
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, effects = list(glow(size = 4)))
  s <- as_spec(p)
  expect_identical(s$layers[[1]]$effects[[1]]$effect, "glow")
  expect_identical(s$layers[[1]]$effects[[1]]$size, 4)
  p2 <- from_spec(s)
  expect_s7_class(p2@layers[[1]]@effects[[1]], GlowSpec)
})

test_that("spec_schema is valid JSON and self-describes", {
  skip_if_not_installed("jsonlite")
  sch <- spec_schema(as = "list")
  expect_identical(sch$title, "vellumplot spec (v1)")
  expect_true("layers" %in% names(sch$properties))
})

# --- slot-list constants drive both round-trip directions --------------------

test_that("a polar coord round-trips every non-default slot", {
  p <- vplot(mtcars) |>
    mark_bar(x = factor(cyl)) |>
    coord_radial(
      theta = "y",
      start = 0.5,
      end = 3,
      reverse = "thetar",
      inner_radius = 0.3
    )
  co <- from_spec(as_spec(p))@coord
  expect_identical(co@kind, "polar")
  expect_identical(co@theta, "y")
  expect_equal(co@start, 0.5)
  expect_equal(co@end, 3)
  expect_identical(co@reverse, "thetar")
  expect_equal(co@rmin, 0.3)
  co <- from_spec(as_spec(cars_pts() |> coord_polar(direction = -1)))@coord
  expect_equal(co@direction, -1)
})

test_that("a coord_trans round-trips its per-axis transforms", {
  p <- cars_pts() |> coord_trans(x = "log10", y = "sqrt")
  co <- from_spec(as_spec(p))@coord
  expect_identical(co@kind, "trans")
  expect_identical(co@xtrans, "log10")
  expect_identical(co@ytrans, "sqrt")
})

test_that("marginal distributions round-trip with their field types intact", {
  p <- cars_pts() |>
    add_marginal(
      type = "histogram",
      sides = "t",
      size = 0.2,
      bins = 12L,
      group = TRUE
    )
  m <- from_spec(as_spec(p))@marginal
  expect_identical(m@type, "histogram")
  expect_identical(m@sides, "t")
  expect_equal(m@size, 0.2)
  expect_type(m@bins, "integer")
  expect_identical(m@bins, 12L)
  expect_true(m@group)
  # an unspecified field falls back to the MarginalSpec default, not a NULL
  expect_equal(m@adjust, 1)
})

test_that("interactivity/animation are refused (not silently dropped) by as_spec()", {
  d <- data.frame(x = 1:6, y = 1:6, g = rep(c("a", "b"), 3))
  base <- vplot(d) |> mark_point(x = x, y = y)
  expect_error(
    as_spec(base |> select_point("s")),
    class = "vellumplot_unserializable"
  )
  expect_error(
    as_spec(base |> select_point("s") |> filter_by("s")),
    class = "vellumplot_unserializable"
  )
  expect_error(
    as_spec(base |> transition_states(g)),
    class = "vellumplot_unserializable"
  )
  expect_error(
    as_spec(base |> inspect_source()),
    class = "vellumplot_unserializable"
  )
  # a plain plot still round-trips
  expect_no_error(from_spec(as_spec(base)))
})

test_that("a per-row href of a column or a constant round-trips through JSON", {
  skip_if_not_installed("jsonlite")
  d <- data.frame(x = 1:2, y = 1:2, u = c("https://a.org", "/b"))
  for (p in list(
    vplot(d) |> mark_point(x = x, y = y, href = u),
    vplot(d) |> mark_point(x = x, y = y, href = "https://c.org")
  )) {
    back <- spec_from_json(spec_to_json(p), trusted = FALSE)
    expect_identical(
      rlang::quo_get_expr(back@layers[[1]]@interactivity$href),
      rlang::quo_get_expr(p@layers[[1]]@interactivity$href)
    )
    expect_identical(plot_svg(back), plot_svg(p))
  }
})

test_that("a per-row tooltip of a column or a constant round-trips through JSON", {
  skip_if_not_installed("jsonlite")
  d <- data.frame(x = 1:3, y = c(2, 5, 3), g = c("a", "b", "c"))
  p <- vplot(d) |>
    mark_point(x = x, y = y, tooltip = g, data_id = g, hover_color = "red")
  ir <- as_spec(p)$layers[[1]]$interactivity
  expect_identical(
    ir,
    list(
      tooltip = list(field = "g"),
      data_id = list(field = "g"),
      hover_color = list(value = "red")
    )
  )
  for (trusted in c(TRUE, FALSE)) {
    back <- spec_from_json(spec_to_json(p), trusted = trusted)
    ia <- back@layers[[1]]@interactivity
    expect_identical(rlang::quo_get_expr(ia$tooltip), quote(g))
    expect_identical(rlang::quo_get_expr(ia$hover_color), "red")
    # the tooltips draw as they did
    expect_identical(plot_svg(back), plot_svg(p))
  }
  # "title: value" lines of columns, as a Vega-Lite import builds them,
  # are their fields, and go back out to Vega-Lite as they came in
  vl <- list(
    data = list(values = list(list(a = 1, b = 3, n = "x"))),
    mark = "point",
    encoding = list(
      x = list(field = "a", type = "quantitative"),
      y = list(field = "b", type = "quantitative"),
      tooltip = list(list(field = "n", title = "Name"), list(field = "b"))
    )
  )
  imported <- spec_from_vegalite(vl)
  expect_identical(
    as_spec(imported)$layers[[1]]$interactivity$tooltip,
    list(list(field = "n", title = "Name"), list(field = "b"))
  )
  back <- spec_from_json(spec_to_json(imported), trusted = FALSE)
  expect_identical(
    rlang::quo_get_expr(back@layers[[1]]@interactivity$tooltip),
    quote(paste0("Name: ", n, "\n", "b: ", b))
  )
  expect_identical(
    spec_to_vegalite(back)$encoding$tooltip,
    spec_to_vegalite(imported)$encoding$tooltip
  )
  # the schema takes them
  skip_if_not_installed("jsonvalidate")
  validator <- getExportedValue("jsonvalidate", "json_validator")
  v <- validator(spec_schema(as = "path"), engine = "ajv")
  expect_true(v(spec_to_json(p)))
  expect_true(v(spec_to_json(imported)))
})

test_that("a per-row expression is refused, and an untrusted spec carries no code there", {
  skip_if_not_installed("jsonlite")
  d <- data.frame(x = 1:3, y = c(2, 5, 3), g = c("a", "b", "c"))
  expect_error(
    as_spec(vplot(d) |> mark_point(x = x, y = y, tooltip = paste(g, x))),
    class = "vellumplot_unserializable"
  )
  p <- vplot(d) |> mark_point(x = x, y = y, tooltip = g)
  edited <- function(ia) {
    x <- jsonlite::fromJSON(spec_to_json(p), simplifyVector = FALSE)
    x$layers[[1]]$interactivity <- ia
    jsonlite::toJSON(x, auto_unbox = TRUE)
  }
  for (ia in list(
    list(tooltip = list(expr = "system('ls')")),
    list(tooltip = list(field = "g", title = "G")),
    list(tooltip = list(field = c("g", "x"))),
    list(onclick = list(field = "g"))
  )) {
    expect_error(
      spec_from_json(edited(ia), trusted = FALSE),
      class = "vellumplot_unsafe_spec"
    )
    expect_error(
      spec_from_json(edited(ia), trusted = TRUE),
      class = "vellumplot_bad_spec"
    )
  }
})

test_that("ordered factors and POSIXct time zones survive a round-trip", {
  d <- data.frame(
    v = ordered(c("lo", "hi", "lo"), levels = c("lo", "hi")),
    t = as.POSIXct("2020-06-01 12:00:00", tz = "America/New_York"),
    y = 1:3
  )
  q <- from_spec(as_spec(vplot(d) |> mark_point(x = v, y = y)))
  expect_true(is.ordered(q@data$v)) # ordering preserved (ordinal, not nominal)
  expect_identical(levels(q@data$v), c("lo", "hi"))
  expect_identical(attr(q@data$t, "tzone"), "America/New_York") # display zone kept
  expect_equal(as.numeric(q@data$t), as.numeric(d$t)) # same instant
})

# --- JSON round-trip fidelity ------------------------------------------------
# JSON has no integer type: `jsonlite` reads every whole number back as an
# integer. A decoder that hands that straight to an S7 <double> prop fails (every
# coord's `start = 0` / `direction = 1` / `rmin = 0` did), so sweep a broad set
# of constructors through the real wire format and require the round-tripped
# spec to render the identical SVG.

# The SVG of a plot, with the per-render accessible-description counter ids
# (`vl<n>-d`) normalised so two renders of the same plot compare equal.
rt_svg <- function(p) {
  gsub("vl[0-9]+", "vl", vellum::vl_scene_svg(vellum::as_vellum_scene(p)))
}

test_that("a JSON round-trip renders identically across constructors", {
  skip_if_not_installed("jsonlite")
  pt <- cars_pts()
  cont <- vplot(mtcars) |> mark_point(x = wt, y = mpg, color = hp)
  disc <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, color = factor(cyl), size = hp)
  cases <- list(
    # every coord (whole-number defaults included)
    coord_cartesian = pt |> coord_cartesian(),
    coord_cartesian_lims = pt |>
      coord_cartesian(xlim = c(2, 5), ylim = c(10, 30)),
    coord_flip = pt |> coord_flip(),
    coord_fixed = pt |> coord_fixed(ratio = 1),
    coord_equal = pt |> coord_equal(),
    coord_polar = pt |> coord_polar(),
    coord_polar_y = pt |> coord_polar(theta = "y", start = 1, direction = -1),
    coord_radial = pt |> coord_radial(inner_radius = 0.2),
    coord_radial_arc = pt |> coord_radial(start = 0, end = 3),
    coord_trans = pt |> coord_trans(x = "log10"),
    # position scales, with whole-number limits / breaks / expand
    scale_x = pt |> scale_x_continuous(limits = c(1, 6), breaks = c(2, 4, 6)),
    scale_y = pt |>
      scale_y_continuous(
        limits = c(10, 40),
        breaks = c(10, 20, 30),
        labels = c("a", "b", "c")
      ),
    scale_expand = pt |> scale_x_continuous(expand = c(0, 1)),
    scale_log = pt |> scale_y_continuous(trans = "log10"),
    lims = pt |> lims(x = c(1, 6), y = c(10, 40)),
    scale_binned = pt |> scale_x_binned(n = 4),
    # colour / size / alpha / shape scales
    colour_cont = cont |> scale_color_continuous(limits = c(0, 400)),
    colour_gradient2 = cont |> scale_color_gradient2(midpoint = 150),
    colour_binned = cont |>
      scale_color_binned(n = 4, breaks = c(100, 200, 300)),
    colour_manual = disc |>
      scale_color_manual(values = c("red", "green", "blue")),
    size = disc |> scale_size(range = c(1, 6), limits = c(0, 400)),
    size_area = disc |> scale_size_area(max_size = 8),
    alpha = vplot(mtcars) |>
      mark_point(x = wt, y = mpg, alpha = hp) |>
      scale_alpha(range = c(0, 1)),
    # guides
    guide_none = disc |> guides(color = "none"),
    guide_legend = disc |> guides(color = guide_legend(reverse = TRUE)),
    guide_colourbar = cont |> guides(color = guide_colourbar(n.breaks = 4)),
    # facets
    facet_wrap = pt |> facet_wrap(~cyl, ncol = 2),
    facet_grid = pt |> facet_grid(am ~ gear),
    # theme and labels
    theme_bw = pt |> theme_bw(),
    theme_setting = disc |> theme(legend.position = "bottom"),
    labs = pt |>
      labs(title = "T", subtitle = "S", x = "X", y = "Y", caption = "C"),
    # stats / marks with whole-number params
    histogram = vplot(mtcars) |> mark_histogram(x = mpg, bins = 10),
    histogram_bw = vplot(mtcars) |> mark_histogram(x = mpg, binwidth = 2),
    bin2d = vplot(mtcars) |> mark_bin2d(x = wt, y = mpg, bins = 5),
    density = vplot(mtcars) |> mark_density(x = mpg, adjust = 1),
    boxplot = vplot(mtcars) |> mark_boxplot(x = factor(cyl), y = mpg),
    dodge = vplot(mtcars) |>
      mark_bar(
        x = factor(cyl),
        fill = factor(am),
        position = position_dodge(width = 1)
      ),
    text = vplot(mtcars) |> mark_text(x = wt, y = mpg, label = cyl, size = 3),
    # effects with whole-number <double> slots
    outline = vplot(mtcars) |>
      mark_point(x = wt, y = mpg, effects = list(outline())),
    shadow = vplot(mtcars) |>
      mark_point(x = wt, y = mpg, effects = list(shadow(x = 1, y = -1))),
    motion = vplot(mtcars) |>
      mark_point(x = wt, y = mpg, effects = list(motion())),
    marginal = pt |> add_marginal(type = "density")
  )
  for (nm in names(cases)) {
    p <- cases[[nm]]
    p2 <- expect_no_error(spec_from_json(spec_to_json(p)), message = nm)
    expect_identical(rt_svg(p2), rt_svg(p), label = nm)
  }
})

test_that("a JSON round-trip keeps every double bit for bit", {
  skip_if_not_installed("jsonlite")
  set.seed(1)
  d <- data.frame(
    v = c(stats::rnorm(40), 0.1, 1 / 3, 1e5, -2.5e-20, NA),
    g = rep(c("a", "b"), length.out = 45)
  )
  back <- spec_from_json(spec_to_json(vplot(d) |> mark_point(x = g, y = v)))
  expect_identical(back@data$v, d$v)
  # a computed scale range keeps its last digit too
  lim <- range(d$v, na.rm = TRUE) / 3
  for (p in list(
    vplot(d) |> mark_density(x = v),
    vplot(d) |> mark_violin(x = g, y = v),
    vplot(d) |> mark_boxplot(x = g, y = v),
    vplot(d) |> mark_point(x = g, y = v) |> scale_y_continuous(limits = lim)
  )) {
    p <- suppressWarnings(p)
    expect_identical(
      suppressWarnings(rt_svg(spec_from_json(spec_to_json(p)))),
      suppressWarnings(rt_svg(p))
    )
  }
  # whole and short numbers are written as before
  json <- spec_to_json(cars_pts())
  expect_match(json, "2.62,")
  expect_no_match(json, "2.6200000")
})

test_that("a JSON round-trip restores double coord slots", {
  skip_if_not_installed("jsonlite")
  p <- cars_pts() |> coord_flip()
  co <- spec_from_json(spec_to_json(p))@coord
  expect_identical(co@kind, "flip")
  expect_type(co@start, "double")
  expect_type(co@direction, "double")
  expect_type(co@rmin, "double")
})

test_that("a JSON round-trip keeps the sides coord_cartesian(expand =) pads", {
  skip_if_not_installed("jsonlite")
  p <- cars_pts() |> coord_flip(expand = c(left = FALSE))
  co <- spec_from_json(spec_to_json(p))@coord
  expect_identical(co@expand_sides, c(TRUE, TRUE, TRUE, FALSE))
  padded <- cars_pts() |> coord_cartesian()
  expect_null(spec_from_json(spec_to_json(padded))@coord@expand_sides)
})

test_that("an untagged whole-number param decodes as double, a tagged one as integer", {
  skip_if_not_installed("jsonlite")
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, size = 3) |>
    mark_histogram(x = mpg, bins = 20L)
  p2 <- spec_from_json(spec_to_json(p))
  expect_identical(p2@layers[[1]]@params$size, 3)
  expect_identical(p2@layers[[2]]@stat_params$bins, 20L)
})

test_that("deferred theme() tweaks on an unthemed plot serialize", {
  p <- cars_pts() |> theme(legend.position = "bottom", panel.spacing = 3)
  expect_no_warning(s <- as_spec(p))
  expect_true(s$theme$deferred)
  expect_identical(s$theme$preset, "gray")
  expect_identical(s$theme$settings$legend.position, "bottom")
  expect_identical(s$theme$settings$panel.spacing, 3)
  # it reads back as a deferred tweak, not an explicit gray theme
  q <- from_spec(s, data = mtcars)
  expect_true(vellumplot:::.is_theme_tweak(q@theme))
  expect_identical(vellumplot:::.theme_of(q)$legend.position, "bottom")
  j <- spec_from_json(spec_to_json(p), data = mtcars)
  expect_true(vellumplot:::.is_theme_tweak(j@theme))
  expect_equal(vellumplot:::.theme_of(j)$panel.spacing, 3)
  # an element tweak is reported as dropped, as when theme() merged at once
  q <- theme(p, axis.text = element_text(colour = "red"))
  expect_warning(as_spec(q), "axis.text")
  # a no-op tweak of a gray default element is not
  r <- theme(p, axis.text = element_text(colour = "grey20"))
  expect_no_warning(as_spec(r))
})

test_that("rich scale names and guide titles get the rich-label message", {
  b <- cars_pts()
  bc <- vplot(transform(mtcars, cyl = factor(cyl))) |>
    mark_point(x = wt, y = mpg, color = cyl)
  rich <- "a rich label .* is not serializable; use a plain string"
  expect_error(spec_to_json(b |> labs(x = vl_tex("\\alpha"))), rich)
  expect_error(
    spec_to_json(b |> scale_x_continuous(name = vl_tex("\\alpha"))),
    rich
  )
  expect_error(
    spec_to_json(b |> scale_x_continuous(name = expression(alpha))),
    rich
  )
  expect_error(
    spec_to_json(
      bc |> guides(colour = guide_legend(title = expression(alpha)))
    ),
    rich
  )
  expect_error(
    spec_to_json(bc |> guides(colour = guide_legend(title = vl_md("**T**")))),
    rich
  )
  # a plain guide title still serializes
  expect_no_error(spec_to_json(
    bc |> guides(colour = guide_legend(title = "T"))
  ))
})

# --- pattern fills ----------------------------------------------------------

test_that("a pattern fill serializes as its recipe and renders identically", {
  skip_if_not_installed("jsonlite")
  bars <- function(pat) vplot(mtcars) |> mark_bar(x = factor(cyl), fill = pat)
  # the gallery's spec-as-data scene
  p <- bars(pattern_stripe())
  s <- as_spec(p)
  expect_identical(
    s$layers[[1]]$params$fill,
    list(
      .pattern = list(
        type = "stripe",
        color = "grey20",
        angle = 45,
        spacing = 4,
        linewidth = 1,
        units = "mm"
      )
    )
  )
  pats <- list(
    stripe = pattern_stripe(angle = 90, spacing = 3, color = "navy"),
    crosshatch = pattern_crosshatch(angle = 135, bg = "white"),
    grid = pattern_grid(linewidth = 0.5),
    dot = pattern_dot(size = 2L),
    checker = pattern_checker(size = 2, units = "pt")
  )
  for (nm in names(pats)) {
    q <- bars(pats[[nm]])
    q2 <- spec_from_json(spec_to_json(q))
    expect_identical(
      vellum::vl_scene_svg(as_vellum_scene(q2)),
      vellum::vl_scene_svg(as_vellum_scene(q)),
      label = nm
    )
    expect_identical(
      plot_manifest(q2)$spec_hash,
      plot_manifest(q)$spec_hash,
      label = nm
    )
  }
})

test_that("a scale_pattern() of pattern objects round-trips", {
  skip_if_not_installed("jsonlite")
  d <- data.frame(g = c("a", "b"), n = c(1, 2))
  p <- vplot(d) |>
    mark_bar(x = g, y = n, pattern = g) |>
    scale_pattern(values = list(pattern_stripe(), pattern_hatch(angle = 30)))
  p2 <- spec_from_json(spec_to_json(p))
  expect_identical(
    vellum::vl_scene_svg(as_vellum_scene(p2)),
    vellum::vl_scene_svg(as_vellum_scene(p))
  )
})

test_that("a constant pattern_hatch() fill round-trips", {
  skip_if_not_installed("jsonlite")
  d <- data.frame(g = c("a", "b"), n = c(1, 2))
  h <- pattern_hatch(angle = 30, spacing = 4, color = "navy")
  p <- vplot(d) |> mark_bar(x = g, y = n, fill = h)
  expect_identical(as_spec(p)$layers[[1]]$params$fill$.pattern$type, "hatch")
  p2 <- spec_from_json(spec_to_json(p))
  expect_s3_class(p2@layers[[1]]@params$fill, "vellum_hatch")
  expect_identical(rt_svg(p2), rt_svg(p))
  expect_identical(rt_svg(from_spec(as_spec(p))), rt_svg(p))
})

test_that("a named manual palette keeps its names through the spec", {
  skip_if_not_installed("jsonlite")
  d <- data.frame(g = c("a", "b", "c"), n = c(1, 2, 3))
  base <- vplot(d) |> mark_bar(x = g, y = n, fill = g)
  named <- base |>
    scale_fill_manual(values = c(c = "red", a = "blue", b = "green"))
  json <- spec_to_json(named)
  expect_match(json, '"palette": {', fixed = TRUE)
  p2 <- spec_from_json(json)
  expect_identical(
    p2@scales[[1]]@palette,
    c(c = "red", a = "blue", b = "green")
  )
  expect_identical(rt_svg(p2), rt_svg(named))
  expect_identical(rt_svg(from_spec(as_spec(named))), rt_svg(named))
  # an unnamed palette is written exactly as before: a plain array
  unnamed <- base |> scale_fill_manual(values = c("red", "blue", "green"))
  expect_identical(
    as_spec(unnamed)$scales[[1]]$palette,
    c("red", "blue", "green")
  )
  expect_match(
    spec_to_json(unnamed, pretty = FALSE),
    '"palette":["red"',
    fixed = TRUE
  )
  # a numeric palette keyed by level (a manual size scale)
  sized <- vplot(d) |>
    mark_point(x = g, y = n, size = g) |>
    scale_size_manual(values = c(b = 2, c = 6, a = 4))
  expect_identical(rt_svg(spec_from_json(spec_to_json(sized))), rt_svg(sized))
})

test_that("labels keyed by break keep their names through the spec", {
  skip_if_not_installed("jsonlite")
  d <- data.frame(g = c("a", "b", "c"), n = c(1, 2, 3))
  base <- vplot(d) |> mark_bar(x = g, y = n, fill = g)
  for (p in list(
    base |> scale_fill_discrete(labels = c(c = "CC", a = "AA", b = "BB")),
    base |> scale_x_discrete(labels = c(c = "CC", a = "AA", b = "BB"))
  )) {
    expect_identical(rt_svg(spec_from_json(spec_to_json(p))), rt_svg(p))
  }
})

test_that("a repeat-named palette is refused, by slot", {
  d <- data.frame(g = c("a", "b"), n = c(1, 2))
  base <- vplot(d) |> mark_bar(x = g, y = n, fill = g)
  expect_error(
    as_spec(base |> scale_fill_manual(values = c(a = "red", a = "blue"))),
    "scale\\(fill\\)\\$palette",
    class = "vellumplot_unserializable"
  )
})

test_that("the schema takes a named palette and named labels", {
  skip_if_not_installed("jsonlite")
  skip_if_not_installed("jsonvalidate")
  validator <- getExportedValue("jsonvalidate", "json_validator")
  v <- validator(spec_schema(as = "path"), engine = "ajv")
  d <- data.frame(g = c("a", "b", "c"), n = c(1, 2, 3))
  p <- vplot(d) |>
    mark_bar(x = g, y = n, fill = g) |>
    scale_fill_manual(values = c(c = "red", a = "blue", b = "green")) |>
    scale_x_discrete(labels = c(c = "CC", a = "AA", b = "BB"))
  expect_true(v(spec_to_json(p)))
})

test_that("a partly named palette is written as its named values", {
  skip_if_not_installed("jsonlite")
  d <- data.frame(g = c("a", "b", "c"), y = 1:3)
  # as in ggplot2, a palette that names any value is looked up by name and
  # its unnamed values go unused
  p <- vplot(d) |>
    mark_point(x = g, y = y, shape = g) |>
    scale_shape_manual(values = c(c = 1, 16, 17))
  expect_identical(as_spec(p)$scales[[1]]$palette, list(c = "circle open"))
  # levels a and b have no shape, so their points are removed with a warning
  expect_identical(
    suppressWarnings(rt_svg(spec_from_json(spec_to_json(p)))),
    suppressWarnings(rt_svg(p))
  )
  filled <- vplot(d) |>
    mark_bar(x = g, y = y, fill = g) |>
    scale_fill_manual(values = c(b = "blue", "red", "green"))
  expect_identical(as_spec(filled)$scales[[1]]$palette, list(b = "blue"))
  expect_identical(
    rt_svg(spec_from_json(spec_to_json(filled))),
    rt_svg(filled)
  )
  sized <- vplot(d) |>
    mark_point(x = g, y = y, size = g) |>
    scale_size_manual(values = c(b = 2, 6, 4))
  # a and c have no size, so their points are removed (with a warning)
  expect_identical(
    suppressWarnings(rt_svg(spec_from_json(spec_to_json(sized)))),
    suppressWarnings(rt_svg(sized))
  )
  # a repeated name on a fully named one is still refused
  expect_error(
    as_spec(
      vplot(d) |>
        mark_point(x = g, y = y, shape = g) |>
        scale_shape_manual(values = c(a = 1, a = 16, b = 17))
    ),
    class = "vellumplot_unserializable"
  )
})

test_that("a hand-built or edited pattern is still refused, by slot", {
  raw <- vellum::vl_pattern(list(vellum::vl_rect_grob()), width = 2, height = 2)
  expect_error(
    as_spec(vplot(mtcars) |> mark_bar(x = factor(cyl), fill = raw)),
    "params\\$fill",
    class = "vellumplot_unserializable"
  )
  mixed <- vplot(data.frame(g = c("a", "b"), n = 1:2)) |>
    mark_bar(x = g, y = n, pattern = g) |>
    scale_pattern(values = list(pattern_stripe(), "red"))
  expect_error(
    as_spec(mixed),
    "mixes patterns",
    class = "vellumplot_unserializable"
  )
  edited <- pattern_stripe()
  edited$width <- 9
  expect_error(
    as_spec(vplot(mtcars) |> mark_bar(x = factor(cyl), fill = edited)),
    class = "vellumplot_unserializable"
  )
})

test_that("the schema takes a pattern fill; Vega-Lite drops it with a note", {
  skip_if_not_installed("jsonvalidate")
  validator <- getExportedValue("jsonvalidate", "json_validator")
  v <- validator(spec_schema(as = "path"), engine = "ajv")
  p <- vplot(mtcars) |>
    mark_bar(x = factor(cyl), fill = pattern_crosshatch(bg = "white"))
  expect_true(v(spec_to_json(p)))
  d <- data.frame(g = c("a", "b"), n = c(1, 2))
  q <- vplot(d) |>
    mark_bar(x = g, y = n, pattern = g) |>
    scale_pattern(values = list(pattern_stripe(), pattern_dot()))
  expect_true(v(spec_to_json(q)))
  named <- vplot(data.frame(g = c("a", "b", "c"), n = 1:3)) |>
    mark_bar(x = g, y = n, pattern = g) |>
    scale_pattern(
      values = list(
        c = pattern_stripe(),
        a = pattern_dot(),
        b = pattern_hatch()
      )
    )
  expect_true(v(spec_to_json(named)))
  expect_false(v(
    '{"version": "1", "layers": [{"mark": "bar", "params": {"fill": {".pattern": {"type": "zigzag"}}}}]}'
  ))
  expect_warning(
    vl <- spec_to_vegalite(
      vplot(mtcars) |> mark_bar(x = cyl, fill = pattern_stripe())
    ),
    "pattern fill"
  )
  expect_null(vl$encoding$color)
})

# Integer stat params -------------------------------------------------------
test_that("an integer stat param survives the round-trip as an integer", {
  p <- vplot(mtcars) |> mark_histogram(x = mpg, bins = 20L)

  b_ir <- from_spec(as_spec(p))@layers[[1]]@stat_params$bins
  expect_true(is.integer(b_ir))
  expect_identical(b_ir, 20L)

  b_json <- spec_from_json(spec_to_json(p))@layers[[1]]@stat_params$bins
  expect_true(is.integer(b_json))
  expect_identical(b_json, 20L)
})

test_that("a double stat param stays a double", {
  p <- vplot(mtcars) |> mark_smooth(x = wt, y = mpg, span = 0.6)
  span <- from_spec(as_spec(p))@layers[[1]]@stat_params$span
  expect_false(is.integer(span))
  expect_equal(span, 0.6)
})

test_that(".channel_from_ir resolves a non-syntactic field name as a column", {
  ch <- vellumplot:::.channel_from_ir(
    list(field = "Sepal Width", type = "quantitative"),
    env = globalenv()
  )
  # A `field` becomes a symbol (not parsed as code), so a name with a space
  # resolves as the column rather than throwing a parse error.
  expect_identical(rlang::quo_get_expr(ch@expr), as.name("Sepal Width"))
})

# The stat-based marks: mark_density_2d() / mark_density_2d_filled(),
# mark_quantile(), and horizontal error bars (orientation on mark_errorbar()).

test_that("the stat marks round-trip through the spec serializer", {
  skip_if_not_installed("MASS")
  skip_if_not_installed("quantreg")
  for (p in list(
    vplot(faithful) |>
      mark_density_2d(x = eruptions, y = waiting, adjust = c(1, 2)),
    vplot(faithful) |> mark_density_2d_filled(x = eruptions, y = waiting),
    vplot(mtcars) |> mark_quantile(x = disp, y = mpg, quantiles = c(0.2, 0.8)),
    vplot(mtcars) |>
      mark_errorbar(y = factor(cyl), xmin = mpg - 1, xmax = mpg + 1)
  )) {
    s <- as_spec(p)
    p2 <- from_spec(s)
    expect_identical(as_spec(p2)$layers, s$layers)
    expect_no_error(vellum::as_vellum_scene(p2))
  }
})

test_that("integer and logical columns keep their type across a round-trip", {
  d <- data.frame(
    i = 1:5,
    b = c(TRUE, FALSE, TRUE, FALSE, TRUE),
    x = as.numeric(1:5)
  )
  p <- vplot(d) |> mark_point(x = x, y = i)
  p2 <- from_spec(as_spec(p))
  expect_type(p2@data$i, "integer")
  expect_type(p2@data$b, "logical")
  expect_type(p2@data$x, "double")
})

test_that("a constant `if_false` colour round-trips as a constant, not a var", {
  s <- list(
    selection = "sel",
    if_false = "red",
    empty = TRUE
  )
  rec <- list(field = "g", type = "nominal", condition = s)
  ch <- vellumplot:::.channel_from_ir(rec, env = globalenv())
  # "red" is a colour name, not a variable reference -- it must remain a plain
  # string, not become a quosure that evaluates the missing symbol `red`.
  expect_identical(ch@condition$if_false, "red")
  expect_false(rlang::is_quosure(ch@condition$if_false))
})

# Facets on non-syntactic column names --------------------------------------
test_that("a facet on a non-syntactic column name round-trips", {
  d <- data.frame(x = 1:6, y = 1:6, grp = rep(c("p", "q"), 3))
  names(d)[3] <- "my group"
  p <- vplot(d) |>
    mark_point(x = x, y = y) |>
    facet_wrap(~`my group`)
  expect_no_error(from_spec(as_spec(p)))
})

test_that("date and date-time limits and breaks round-trip through JSON", {
  skip_if_not_installed("jsonlite")
  d <- data.frame(
    day = as.Date("2020-01-01") + c(0, 10, 20),
    at = as.POSIXct("2020-01-01 06:00:00", tz = "America/New_York") +
      3600 * c(0, 5, 10),
    y = c(1, 3, 2)
  )
  lim <- as.Date(c("2019-12-15", "2020-02-01"))
  brk <- as.Date(c("2020-01-01", "2020-01-15"))
  dates <- vplot(d) |>
    mark_point(x = day, y = y, color = day) |>
    scale_x_date(limits = lim, breaks = brk) |>
    scale_colour_date(limits = as.Date(c("2020-01-01", NA)))
  q <- spec_from_json(spec_to_json(dates))
  expect_identical(q@scales[[1]]@domain, lim)
  expect_identical(q@scales[[1]]@breaks, brk)
  expect_identical(q@scales[[2]]@domain, as.Date(c("2020-01-01", NA)))
  expect_identical(rt_svg(q), rt_svg(dates))
  expect_identical(rt_svg(from_spec(as_spec(dates))), rt_svg(dates))

  tlim <- as.POSIXct(
    c("2020-01-01 00:00:00", "2020-01-02 00:00:00"),
    tz = "America/New_York"
  )
  times <- vplot(d) |>
    mark_point(x = at, y = y) |>
    scale_x_datetime(limits = tlim, breaks = tlim[1] + 3600 * c(6, 12))
  q <- spec_from_json(spec_to_json(times))
  expect_equal(as.numeric(q@scales[[1]]@domain), as.numeric(tlim))
  expect_identical(attr(q@scales[[1]]@domain, "tzone"), "America/New_York")
  expect_identical(rt_svg(q), rt_svg(times))
})

test_that("times of day round-trip through JSON as seconds", {
  skip_if_not_installed("jsonlite")
  skip_if_not_installed("hms")
  d <- data.frame(
    t = hms::hms(hours = c(1, 5, NA), minutes = c(0, 30, 0)),
    y = c(1, 3, 2)
  )
  p <- vplot(d) |>
    mark_point(x = t, y = y) |>
    scale_x_time(
      limits = hms::hms(hours = c(0, 12)),
      breaks = hms::hms(hours = c(3, 6))
    )
  ir <- as_spec(p)
  # JSON would write an hms as text it cannot read back
  expect_identical(ir$data$value_types$t, "hms")
  expect_identical(ir$data$values$t, c(3600, 19800, NA))
  expect_identical(ir$scales[[1]]$domain, list(.hms = I(c(0, 43200))))
  for (trusted in c(TRUE, FALSE)) {
    q <- spec_from_json(spec_to_json(p), trusted = trusted)
    expect_identical(q@data$t, d$t)
    expect_identical(q@scales[[1]]@domain, hms::hms(hours = c(0, 12)))
    expect_identical(q@scales[[1]]@breaks, hms::hms(hours = c(3, 6)))
    expect_identical(rt_svg(q), rt_svg(p))
  }
  # the schema takes them
  skip_if_not_installed("jsonvalidate")
  validator <- getExportedValue("jsonvalidate", "json_validator")
  v <- validator(spec_schema(as = "path"), engine = "ajv")
  expect_true(v(spec_to_json(p)))
  # a record of anything but seconds is refused
  ir$scales[[1]]$domain <- list(.hms = c("01:00:00", "02:00:00"))
  expect_error(
    from_spec(ir),
    "numbers of seconds",
    class = "vellumplot_unsafe_spec"
  )
})

test_that("the schema takes date limits and breaks", {
  skip_if_not_installed("jsonlite")
  skip_if_not_installed("jsonvalidate")
  validator <- getExportedValue("jsonvalidate", "json_validator")
  v <- validator(spec_schema(as = "path"), engine = "ajv")
  d <- data.frame(day = as.Date("2020-01-01") + 0:2, y = 1:3)
  p <- vplot(d) |>
    mark_point(x = day, y = y) |>
    scale_x_date(
      limits = as.Date(c("2019-12-15", NA)),
      breaks = as.Date(c("2020-01-01", "2020-01-02"))
    )
  expect_true(v(spec_to_json(p)))
})

test_that("a date record in an untrusted spec is checked before it is read", {
  skip_if_not_installed("jsonlite")
  d <- data.frame(day = as.Date("2020-01-01") + 0:2, y = 1:3)
  p <- vplot(d) |>
    mark_point(x = day, y = y) |>
    scale_x_date(limits = as.Date(c("2019-12-15", "2020-02-01")))
  ir <- as_spec(p)
  with_domain <- function(dom) {
    ir$scales[[1]]$domain <- dom
    json <- jsonlite::toJSON(ir, auto_unbox = TRUE, na = "null", digits = NA)
    jsonlite::fromJSON(json, simplifyVector = TRUE, simplifyDataFrame = FALSE)
  }
  refused <- function(dom, msg) {
    expect_error(
      from_spec(with_domain(dom)),
      msg,
      class = "vellumplot_unsafe_spec"
    )
  }
  refused(
    list(.Date = "2020-01-01", code = "x"),
    "scales\\[\\[1\\]\\]\\$domain"
  )
  refused(list(.Date = "2020-01-01", .POSIXct = "2020-01-01"), "one of")
  refused(list(.Date = c(20200101, 20200102)), "strings or null")
  refused(list(.Date = list(list(year = 2020))), "strings or null")
  refused(
    list(.POSIXct = "2020-01-01 00:00:00", tz = "Mars/Base"),
    "OlsonNames"
  )
  refused(list(.Date = c("2020-01-01", "soon")), "`soon` is not a date")
  # a trusted spec gets the same located message, as a reading error
  expect_error(
    from_spec(with_domain(list(.Date = "soon")), trusted = TRUE),
    "scales\\[\\[1\\]\\]\\$domain",
    class = "vellumplot_bad_spec"
  )
  # a well-formed record reads back
  expect_identical(
    from_spec(with_domain(list(.Date = c("2019-12-15", NA))))@scales[[
      1
    ]]@domain,
    as.Date(c("2019-12-15", NA))
  )
})

test_that("a scale's limits in a spec are two values, or refused by name", {
  skip_if_not_installed("jsonlite")
  d <- data.frame(t = .new_hms(c(0, 3600)), day = Sys.Date() + 0:1, y = 1:2)
  read_with <- function(p, dom, trusted = FALSE) {
    x <- jsonlite::fromJSON(spec_to_json(p), simplifyVector = FALSE)
    x$scales[[1]]$domain <- dom
    spec_from_json(
      jsonlite::toJSON(x, auto_unbox = TRUE, null = "null", digits = NA),
      trusted = trusted
    )
  }
  times <- vplot(d) |>
    mark_point(x = t, y = y) |>
    scale_x_time(limits = .new_hms(c(0, 7200)))
  dates <- vplot(d) |>
    mark_point(x = day, y = y) |>
    scale_x_date(limits = as.Date(c("2020-01-01", "2020-02-01")))
  numbers <- vplot(d) |>
    mark_point(x = y, y = y) |>
    scale_x_continuous(limits = c(0, 5))
  # a scalar time record (or a record of one value) passes the JSON reader
  # as one value, which no scale can use as its limits
  for (case in list(
    list(times, list(.hms = 5)),
    list(times, list(.hms = list(0, 1, 2))),
    list(dates, list(.Date = "2020-01-01")),
    list(numbers, 5),
    list(numbers, list(0, 1, 2))
  )) {
    expect_error(
      read_with(case[[1]], case[[2]]),
      "scales\\[\\[1\\]\\]\\$domain",
      class = "vellumplot_unsafe_spec"
    )
    expect_error(
      read_with(case[[1]], case[[2]], trusted = TRUE),
      "two values",
      class = "vellumplot_bad_spec"
    )
  }
  # a discrete scale's limits are its levels, any number of them
  lv <- vplot(data.frame(g = c("a", "b"), y = 1:2)) |>
    mark_point(x = g, y = y) |>
    scale_x_discrete(limits = c("b", "a", "c"))
  expect_identical(
    spec_from_json(spec_to_json(lv))@scales[[1]]@domain,
    c("b", "a", "c")
  )
  # the schema takes a time record's values as an array only
  skip_if_not_installed("jsonvalidate")
  validator <- getExportedValue("jsonvalidate", "json_validator")
  v <- validator(spec_schema(as = "path"), engine = "ajv")
  expect_true(v(spec_to_json(times)))
  x <- jsonlite::fromJSON(spec_to_json(times), simplifyVector = FALSE)
  x$scales[[1]]$domain <- list(.hms = 5)
  expect_false(v(jsonlite::toJSON(x, auto_unbox = TRUE)))
})

test_that("a single date, date-time or time-of-day break is written as an array", {
  skip_if_not_installed("jsonlite")
  skip_if_not_installed("jsonvalidate")
  validator <- getExportedValue("jsonvalidate", "json_validator")
  v <- validator(spec_schema(as = "path"), engine = "ajv")
  d <- data.frame(
    day = as.Date("2020-01-10") + 0:2,
    at = as.POSIXct("2020-01-10", tz = "UTC") + 3600 * 0:2,
    t = .new_hms(c(0, 3600, 7200)),
    y = 1:3
  )
  plots <- list(
    vplot(d) |>
      mark_point(x = day, y = y) |>
      scale_x_date(breaks = as.Date("2020-01-11")),
    vplot(d) |>
      mark_point(x = at, y = y) |>
      scale_x_datetime(breaks = as.POSIXct("2020-01-10 01:00", tz = "UTC")),
    vplot(d) |>
      mark_point(x = t, y = y) |>
      scale_x_time(breaks = .new_hms(3600))
  )
  for (p in plots) {
    json <- spec_to_json(p)
    expect_true(v(json))
    expect_identical(
      spec_from_json(json)@scales[[1]]@breaks,
      p@scales[[1]]@breaks
    )
  }
  # a scalar from a file written before still reads, as one break
  x <- jsonlite::fromJSON(spec_to_json(plots[[1]]), simplifyVector = FALSE)
  x$scales[[1]]$breaks <- list(.Date = "2020-01-11")
  back <- spec_from_json(jsonlite::toJSON(x, auto_unbox = TRUE))
  expect_identical(back@scales[[1]]@breaks, as.Date("2020-01-11"))
})

test_that("a date record reads only whole dates, epoch milliseconds and its zone", {
  skip_if_not_installed("jsonlite")
  d <- data.frame(day = as.Date("2020-01-01") + 0:2, y = 1:3)
  p <- vplot(d) |>
    mark_point(x = day, y = y) |>
    scale_x_date(limits = as.Date(c("2019-12-15", "2020-02-01")))
  ir <- as_spec(p)
  with_domain <- function(dom, type = "date") {
    ir$scales[[1]]$domain <- dom
    ir$scales[[1]]$type <- type
    json <- jsonlite::toJSON(ir, auto_unbox = TRUE, na = "null", digits = NA)
    jsonlite::fromJSON(json, simplifyVector = TRUE, simplifyDataFrame = FALSE)
  }
  refused <- function(dom, msg, type = "date") {
    expect_error(
      from_spec(with_domain(dom, type)),
      msg,
      class = "vellumplot_unsafe_spec"
    )
  }
  # text after a date or a date-time is not part of it
  refused(list(.Date = c("2020-01-01junk", NA)), "2020-01-01junk")
  refused(
    list(.POSIXct = c("2020-01-01 00:00:00 tomorrow", NA)),
    "is not a date-time",
    type = "datetime"
  )
  # an object under the tag is no array of dates
  refused(list(.Date = list(a = "2020-01-01", b = "2020-02-01")), "array")
  # date-times as epoch milliseconds, as Vega-Lite writes them, and as
  # minutes without seconds
  at <- from_spec(with_domain(
    list(.POSIXct = c(1577836800000, NA), tz = "UTC"),
    "datetime"
  ))@scales[[1]]@domain
  expect_identical(at, as.POSIXct(c("2020-01-01", NA), tz = "UTC"))
  at <- from_spec(with_domain(
    list(.POSIXct = c("2020-01-01 06:30", NA)),
    "datetime"
  ))@scales[[1]]@domain
  expect_identical(format(at[1], tz = "UTC"), "2020-01-01 06:30:00")
  # epoch milliseconds within a JavaScript date's range, and not mixed with
  # text
  refused(
    list(.POSIXct = c(1e300, 0), tz = "UTC"),
    "8.64e15",
    type = "datetime"
  )
  refused(
    list(.POSIXct = list(0, "2020-01-01 00:00:00"), tz = "UTC"),
    "mixes",
    type = "datetime"
  )
  # a date-time in the session's zone keeps it, on a scale and in the data
  local <- as.POSIXct(c("2020-01-01 00:00", "2020-01-02 00:00"))
  lp <- vplot(data.frame(t = local, y = 1:2)) |>
    mark_line(x = t, y = y) |>
    scale_x_datetime(limits = local)
  expect_identical(as_spec(lp)$scales[[1]]$domain$tz, "")
  back <- spec_from_json(spec_to_json(lp))
  expect_identical(back@scales[[1]]@domain, local)
  expect_identical(back@data$t, local)
})

test_that("inline data reads only whole dates and date-times and known zones", {
  skip_if_not_installed("jsonlite")
  d <- data.frame(
    day = as.Date(c("2020-01-01", NA)),
    at = as.POSIXct(c("2020-01-01 10:30:00", NA), tz = "Europe/Berlin"),
    clock = .new_hms(c(3600, NA)),
    y = 1:2
  )
  p <- vplot(d) |> mark_point(x = day, y = y)
  back <- spec_from_json(spec_to_json(p))
  expect_identical(back@data$day, d$day)
  expect_identical(back@data$at, d$at)
  expect_identical(back@data$clock, d$clock)
  ir <- jsonlite::fromJSON(
    spec_to_json(p),
    simplifyVector = TRUE,
    simplifyDataFrame = FALSE
  )
  refused <- function(ir, msg, where) {
    err <- expect_error(from_spec(ir), msg, class = "vellumplot_unsafe_spec")
    expect_identical(err$field, where)
  }
  bad <- ir
  bad$data$values$day[1] <- "2020-01-01junk"
  refused(bad, "2020-01-01junk", "data$values$day")
  bad$data$values$day[1] <- "garbage"
  refused(bad, "garbage", "data$values$day")
  # a trusted spec reports the same, without the untrusted-spec class
  expect_error(from_spec(bad, trusted = TRUE), class = "vellumplot_bad_spec")
  bad <- ir
  bad$data$values$at[1] <- "2020-01-01 10:30:00 tomorrow"
  refused(bad, "is not a date-time", "data$values$at")
  bad <- ir
  bad$data$value_tz$at <- "Mars/Olympus_Mons"
  refused(bad, "OlsonNames", "data$values$at")
  bad <- ir
  bad$data$values$clock <- c("noon", NA)
  refused(bad, "seconds", "data$values$clock")
})

test_that("spec_from_json() refuses a date interval the axis cannot step by", {
  d <- data.frame(day = as.Date("2020-01-01") + 0:100, y = 1:101)
  p <- vplot(d) |>
    mark_line(x = day, y = y) |>
    scale_x_date(date_breaks = "1 month", date_minor_breaks = "1 week")
  j <- spec_to_json(p)
  expect_error(
    spec_from_json(sub("1 month", "1 fortnight", j, fixed = TRUE)),
    "date_breaks.*1 fortnight"
  )
  expect_error(
    spec_from_json(sub("1 week", "6 hours", j, fixed = TRUE)),
    "date_minor_breaks.*6 hours"
  )
  # a scale built by hand is checked too
  expect_error(
    ScaleSpec(aesthetic = "x", type = "time", date_breaks = "1 fortnight"),
    "date_breaks"
  )
  expect_no_error(spec_from_json(j))
})

test_that("from_spec() with new data warns that per-row nudges are lost", {
  d <- data.frame(a = c(1, 2, 3), b = c(2, 5, 3), g = c("p", "q", "r"))
  p <- vplot(d) |>
    mark_point(x = a, y = b, position = position_nudge(x = c(0.1, 0.2, 0.3))) |>
    mark_text(x = a, y = b, label = g, nudge_y = c(1, 2, 3))
  spec <- as_spec(p)
  # the spec's own data keeps the nudges
  expect_no_warning(from_spec(spec))
  # new data has no hidden column, so each layer says what it loses
  w <- character()
  withCallingHandlers(
    from_spec(spec, data = d),
    warning = function(cnd) {
      w <<- c(w, conditionMessage(cnd))
      invokeRestart("muffleWarning")
    }
  )
  expect_length(w, 2L)
  expect_match(w[1], "Layer 1 loses its per-row nudge.*position_nudge_x_1")
  expect_match(w[2], "Layer 2 loses its per-row nudge.*nudge_y_2")
  # a scalar nudge needs no column
  scalar <- vplot(d) |> mark_text(x = a, y = b, label = g, nudge_y = 1)
  expect_no_warning(from_spec(as_spec(scalar), data = d))
})

test_that("a spec's layers pass the checks a layer constructor makes", {
  ir <- as_spec(vplot(mtcars) |> mark_point(x = wt, y = mpg))
  bad_position <- ir
  bad_position$layers[[1]]$position <- "stack_bogus"
  expect_error(
    from_spec(bad_position, data = mtcars, trusted = TRUE),
    "does not support",
    class = "vellumplot_bad_spec"
  )
  bad_mark <- ir
  bad_mark$layers[[1]]$mark <- "pointz"
  expect_error(
    from_spec(bad_mark, data = mtcars, trusted = TRUE),
    "must name a mark",
    class = "vellumplot_bad_spec"
  )
  hist <- as_spec(vplot(mtcars) |> mark_histogram(x = mpg))
  hist$layers[[1]]$stat_params$bins <- -3
  expect_error(
    from_spec(hist, data = mtcars, trusted = TRUE),
    "whole number",
    class = "vellumplot_bad_spec"
  )
  smooth <- as_spec(vplot(mtcars) |> mark_smooth(x = wt, y = mpg))
  smooth$layers[[1]]$stat_params$level <- 2
  expect_error(
    from_spec(smooth, data = mtcars, trusted = TRUE),
    "between 0 and 1",
    class = "vellumplot_bad_spec"
  )
})

test_that("spec_diagnose() reports an invalid layer by its field", {
  ir <- as_spec(vplot(mtcars) |> mark_point(x = wt, y = mpg))
  ir$layers[[1]]$position <- "stack_bogus"
  d <- spec_diagnose(ir, data = mtcars)
  expect_false(d$ok)
  expect_identical(d$diagnostics[[1]]$field, "layers[[1]]$position")
})

test_that("a layer's constructor round-trips, and is written only when implied by neither mark nor stat", {
  d <- data.frame(n = c(3, 5), part = c("a", "b"))
  spiral <- vplot(d) |> mark_spoke(x = n, y = n, angle = 1, radius = 1)
  ir <- as_spec(spiral)
  expect_identical(ir$layers[[1]][["function"]], "mark_spoke")
  expect_identical(
    from_spec(ir, data = d)@layers[[1]]@constructor,
    "mark_spoke"
  )
  # a pie is implied by its bar's pie marker; a donut also by its hole
  for (f in c("mark_pie", "mark_donut")) {
    p <- vplot(d) |> get(f)(value = n, fill = part)
    ir <- as_spec(p)
    expect_null(ir$layers[[1]][["function"]])
    expect_identical(from_spec(ir, data = d)@layers[[1]]@constructor, f)
  }
  dens <- vplot(mtcars) |> mark_density(x = mpg)
  ir <- as_spec(dens)
  expect_null(ir$layers[[1]][["function"]])
  expect_identical(
    from_spec(ir, data = mtcars)@layers[[1]]@constructor,
    "mark_density"
  )
})

test_that("a spec without layer constructors derives them from mark and stat", {
  ir <- as_spec(
    vplot(mtcars) |> mark_qq(sample = mpg) |> mark_point(x = wt, y = mpg)
  )
  ir$layers <- lapply(ir$layers, function(l) {
    l[["function"]] <- NULL
    l
  })
  p <- from_spec(ir, data = mtcars)
  expect_identical(
    vapply(p@layers, function(l) l@constructor, ""),
    c("mark_qq", "mark_point")
  )
})

test_that("a spec naming an unknown layer constructor is refused", {
  ir <- as_spec(vplot(mtcars) |> mark_point(x = wt, y = mpg))
  ir$layers[[1]][["function"]] <- "system"
  expect_error(from_spec(ir, data = mtcars), "function")
  expect_error(
    from_spec(ir, data = mtcars, trusted = TRUE),
    class = "vellumplot_bad_spec"
  )
})

test_that("a spec's layer function must name a layer constructor", {
  ir <- as_spec(vplot(mtcars) |> mark_point(x = wt, y = mpg))
  ir$layers[[1]][["function"]] <- "vconcat"
  expect_error(
    from_spec(ir, data = mtcars, trusted = TRUE),
    "layer constructor",
    class = "vellumplot_bad_spec"
  )
})

test_that("a layer's own data round-trips through JSON and draws the same plot", {
  skip_if_not_installed("jsonlite")
  plots <- list(
    expand_limits = cars_pts() |> expand_limits(x = 0, y = c(0, 50)),
    expand_facet = cars_pts() |>
      facet_wrap(~cyl) |>
      expand_limits(x = 0, cyl = 4),
    annotate = cars_pts() |>
      annotate("text", x = 4, y = 30, label = "note") |>
      annotate("rect", xmin = 2, xmax = 3, ymin = 10, ymax = 20, alpha = 0.2) |>
      annotate("segment", x = 1, y = 12, xend = 2, yend = 14),
    layer_data = cars_pts() |>
      mark_point(x = wt, y = mpg, data = head(mtcars), colour = "red"),
    dated = vplot(data.frame(t = as.Date("2020-01-01") + 0:4, y = 1:5)) |>
      mark_line(x = t, y = y) |>
      expand_limits(x = as.Date("2019-12-01"))
  )
  for (nm in names(plots)) {
    p <- plots[[nm]]
    back <- spec_from_json(spec_to_json(p))
    expect_identical(rt_svg(back), rt_svg(p), label = nm)
  }
  # the annotation flag survives, so the axes keep the data layer's titles
  back <- spec_from_json(spec_to_json(plots$annotate))
  expect_true(all(vapply(back@layers[-1], function(L) L@annotation, NA)))
  expect_identical(back@layers[[2]]@data, plots$annotate@layers[[2]]@data)
})

test_that("a spec read from JSON checks a layer's fields against its own data", {
  skip_if_not_installed("jsonlite")
  spec <- as_spec(cars_pts() |> annotate("text", x = 4, y = 30, label = "a"))
  # the annotation's columns are its own, not the plot's
  expect_no_error(from_spec(spec))
  spec$layers[[2]]$encoding$label$field <- "wt"
  expect_error(from_spec(spec), class = "vellumplot_unsafe_spec")
})
