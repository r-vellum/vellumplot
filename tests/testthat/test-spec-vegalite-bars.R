# spec_to_vegalite() / spec_from_vegalite(): Vega-Lite bars, stacks, orientation and discrete y order.

test_that("a counted bar chart exports its count and orientation", {
  vl <- spec_to_vegalite(vplot(mtcars) |> mark_bar(x = cyl))
  expect_identical(vl$encoding$x$field, "cyl")
  expect_identical(vl$encoding$y$aggregate, "count")
  expect_null(vl$mark$orient)
  # mark_bar(y = ) counts along x, in horizontal bars
  vl <- spec_to_vegalite(vplot(mtcars) |> mark_bar(y = cyl))
  expect_identical(vl$encoding$y$field, "cyl")
  expect_identical(vl$encoding$x$aggregate, "count")
  expect_identical(vl$mark$orient, "horizontal")
})

test_that("bars along a discrete y export as horizontal", {
  d <- data.frame(g = c("a", "b"), v = c(3, 4))
  vl <- spec_to_vegalite(vplot(d) |> mark_bar(y = g, x = v))
  expect_identical(vl$mark$orient, "horizontal")
  expect_identical(vl$encoding$x$field, "v")
  expect_null(vl$encoding$x$aggregate)
  expect_null(spec_to_vegalite(vplot(d) |> mark_bar(x = g, y = v))$mark$orient)
})

test_that("stacked bars and areas export the level order vellumplot stacks in", {
  d <- data.frame(
    g = rep(c("a", "b"), each = 3),
    x = rep(1:3, 2),
    f = factor(rep(c("p", "q", "r"), 2), levels = c("q", "r", "p")),
    n = 1:6
  )
  # Vega-Lite stacks bars and areas in descending order of the field, which
  # puts the first level on top only when the levels ascend: levels in
  # another order stack by their position, the first on top
  order <- list(
    field = "vellumplot_stack_order",
    type = "quantitative",
    sort = "descending"
  )
  calc <- list(list(
    calculate = "indexof(['q','r','p'], datum['f'])",
    as = "vellumplot_stack_order"
  ))
  for (p in list(
    vplot(d) |> mark_bar(x = g, y = n, fill = f),
    vplot(d) |> mark_bar(y = g, x = n, fill = f),
    vplot(d) |> mark_area(x = x, y = n, fill = f)
  )) {
    vl <- spec_to_vegalite(p)
    expect_identical(vl$encoding$order, order)
    expect_identical(vl$transform, calc)
  }
  # levels already ascending, and bars that do not stack, need no order
  asc <- transform(d, f = as.character(f))
  for (p in list(
    vplot(asc) |> mark_bar(x = g, y = n, fill = f),
    vplot(d) |> mark_bar(x = g, y = n, fill = f, position = "dodge")
  )) {
    vl <- spec_to_vegalite(p)
    expect_null(vl$encoding$order)
    expect_null(vl$transform)
  }
  # the import leaves the computed order out
  vl <- spec_to_vegalite(vplot(d) |> mark_bar(x = g, y = n, fill = f))
  back <- expect_no_warning(spec_from_vegalite(vl))
  expect_identical(names(back@layers[[1]]@encoding), c("x", "y", "fill"))
  validate <- vegalite_validator()
  expect_true(validate(spec_to_vegalite(
    vplot(d) |> mark_bar(x = g, y = n, fill = f),
    json = TRUE
  )))
})

test_that("a reversed stack sorts its stacking order ascending", {
  d <- data.frame(
    g = rep(c("a", "b"), each = 2),
    f = rep(c("u", "v"), 2),
    n = 1:4
  )
  calc <- list(list(
    calculate = "indexof(['u','v'], datum['f'])",
    as = "vellumplot_stack_order"
  ))
  # the first level at the bottom: Vega-Lite stacks ascending orders from
  # the baseline, so even ascending levels need the computed order
  for (pos in list(
    position_stack(reverse = TRUE),
    position_fill(reverse = TRUE)
  )) {
    p <- vplot(d) |> mark_bar(x = g, y = n, fill = f, position = pos)
    vl <- spec_to_vegalite(p)
    expect_identical(
      vl$encoding$order,
      list(field = "vellumplot_stack_order", type = "quantitative")
    )
    expect_identical(vl$transform, calc)
    back <- expect_no_warning(spec_from_vegalite(vl))
    expect_true(back@layers[[1]]@stat_params$position_reverse)
    expect_identical(back@layers[[1]]@position, pos$type)
    expect_identical(spec_to_vegalite(back), vl)
  }
  # levels in another order keep their position, sorted the same way
  rev <- vplot(transform(d, f = factor(f, levels = c("v", "u")))) |>
    mark_bar(x = g, y = n, fill = f, position = position_stack(reverse = TRUE))
  vl <- spec_to_vegalite(rev)
  expect_null(vl$encoding$order$sort)
  expect_match(vl$transform[[1]]$calculate, "['v','u']", fixed = TRUE)
  expect_identical(spec_to_vegalite(spec_from_vegalite(vl)), vl)
})

test_that("a missing fill group is last in the stacking order", {
  d <- data.frame(
    g = rep(c("a", "b"), each = 3),
    f = rep(c("u", "v", NA), 2),
    n = 1:6
  )
  # vellumplot stacks a missing group at the bottom (on top of a reversed
  # stack), which the computed order makes the last level, where indexof()
  # would make it -1
  calc <- paste0(
    "isValid(datum['f']) ? indexof(['u','v'], datum['f']) : 2"
  )
  for (pos in list("stack", position_stack(reverse = TRUE))) {
    vl <- spec_to_vegalite(
      vplot(d) |> mark_bar(x = g, y = n, fill = f, position = pos)
    )
    expect_identical(vl$transform[[1]]$calculate, calc)
    expect_identical(spec_to_vegalite(spec_from_vegalite(vl)), vl)
  }
})

test_that("stacked levels in another order round-trip through Vega-Lite", {
  d <- data.frame(
    g = rep(c("a", "b"), each = 3),
    f = factor(rep(c("p", "q", "r"), 2), levels = c("q", "r", "p")),
    n = 1:6
  )
  vl <- spec_to_vegalite(vplot(d) |> mark_bar(x = g, y = n, fill = f))
  back <- spec_from_vegalite(vl)
  expect_identical(back@layers[[1]]@position, "stack")
  expect_identical(spec_to_vegalite(back), vl)
})

test_that("ungrouped bars sharing a band keep their position through Vega-Lite", {
  d <- data.frame(x = c("a", "a", "b"), y = c(1, 2, 3))
  # vellumplot stacks them by default, as Vega-Lite does, so the export
  # writes no stack and the import reads it back as a stack
  stacked <- vplot(d) |> mark_bar(x = x, y = y)
  vl <- spec_to_vegalite(stacked)
  expect_false("stack" %in% names(vl$encoding$y))
  expect_identical(spec_from_vegalite(vl)@layers[[1]]@position, "stack")
  # overlapping ones say so
  overlap <- vplot(d) |> mark_bar(x = x, y = y, position = "identity")
  vl <- spec_to_vegalite(overlap)
  expect_true("stack" %in% names(vl$encoding$y))
  expect_null(vl$encoding$y$stack)
  expect_identical(
    as_spec(spec_from_vegalite(vl))$layers[[1]]$position,
    as_spec(overlap)$layers[[1]]$position
  )
  # a count has one bar per band: nothing to stack, and nothing written
  vl <- spec_to_vegalite(vplot(d) |> mark_bar(x = x, position = "identity"))
  expect_identical(vl$encoding$y, list(aggregate = "count"))
})

test_that("a discrete y runs up from its first level, its dodge groups too", {
  d <- data.frame(g = c("a", "b", "a"), h = c("p", "p", "q"), v = c(1, 2, 3))
  vl <- spec_to_vegalite(
    vplot(d) |> mark_bar(y = g, x = v, fill = h, position = "dodge")
  )
  # Vega-Lite runs a band scale down from the top
  expect_true(vl$encoding$y$scale$reverse)
  expect_true(vl$encoding$yOffset$scale$reverse)
  expect_identical(spec_to_vegalite(spec_from_vegalite(vl)), vl)
  # a discrete x is left as it is
  vl <- spec_to_vegalite(vplot(d) |> mark_bar(x = g, y = v))
  expect_null(vl$encoding$x$scale$reverse)
  validate <- vegalite_validator()
  expect_true(validate(spec_to_vegalite(
    vplot(d) |> mark_bar(y = g, x = v, fill = h, position = "dodge"),
    json = TRUE
  )))
})

test_that("a discrete y with no reverse imports top down, as Vega-Lite draws it", {
  # the y labels of a rendered plot, top down, panel by panel (left first)
  top_down <- function(p, levs = c("a", "b", "c", "d", "NA")) {
    svg <- plot_svg(p)
    tags <- regmatches(svg, gregexpr("<text[^>]*>[^<]*</text>", svg))[[1]]
    lab <- sub("<text[^>]*>([^<]*)</text>", "\\1", tags)
    num <- function(a) {
      as.numeric(sub(paste0('.* ', a, '="([-0-9.]+)".*'), "\\1", tags))
    }
    tx <- as.numeric(sub(".*matrix\\(1 0 0 1 ([-0-9.]+) .*", "\\1", tags))
    x <- num("x") + ifelse(is.na(tx), 0, tx)
    keep <- lab %in% levs
    lab[keep][order(round(x[keep]), num("y")[keep])]
  }
  vals <- list(
    list(g = "a", v = 1, f = "p"),
    list(g = "b", v = 2, f = "p"),
    list(g = "c", v = 3, f = "q"),
    list(g = "d", v = 4, f = "q")
  )
  vl <- list(
    data = list(values = vals),
    mark = "bar",
    encoding = list(
      y = list(field = "g", type = "nominal"),
      x = list(field = "v", type = "quantitative")
    )
  )
  # (the orders below are the ones Vega-Lite 5 draws these specs in)
  back <- expect_no_warning(spec_from_vegalite(vl))
  expect_identical(levels(back@data$g), c("d", "c", "b", "a"))
  expect_identical(top_down(back), c("a", "b", "c", "d"))
  # an ascending sort is the default; a descending one runs d to a
  asc <- vl
  asc$encoding$y$sort <- "ascending"
  expect_identical(top_down(spec_from_vegalite(asc)), c("a", "b", "c", "d"))
  desc <- vl
  desc$encoding$y$sort <- "descending"
  expect_identical(top_down(spec_from_vegalite(desc)), c("d", "c", "b", "a"))
  # a sort array is the order from the top
  arr <- vl
  arr$encoding$y$sort <- list("b", "a", "d", "c")
  expect_identical(top_down(spec_from_vegalite(arr)), c("b", "a", "d", "c"))
  # a one-value array puts that value on top; the values an array leaves
  # out follow in the data's order, as Vega-Lite sorts them
  one <- vl
  one$encoding$y$sort <- list("c")
  one$data$values <- vals[c(4, 2, 3, 1)]
  expect_identical(top_down(spec_from_vegalite(one)), c("c", "d", "b", "a"))
  one$encoding$y$sort <- "c"
  expect_identical(
    top_down(expect_no_warning(spec_from_vegalite(one))),
    c("c", "d", "b", "a")
  )
  arr$encoding$y$sort <- list("c", "a")
  arr$data$values <- vals[c(4, 2, 3, 1)]
  expect_identical(top_down(spec_from_vegalite(arr)), c("c", "a", "d", "b"))
  # a null sort is the data's order
  unsorted <- vl
  unsorted$data$values <- vals[c(2, 4, 1, 3)]
  unsorted$encoding$y["sort"] <- list(NULL)
  expect_identical(
    top_down(expect_no_warning(spec_from_vegalite(unsorted))),
    c("b", "d", "a", "c")
  )
  # two fields on y in two layers share one order over both
  two <- list(
    data = list(
      values = list(
        list(g = "b", h = "d", v = 1),
        list(g = "a", h = "c", v = 2)
      )
    ),
    layer = list(
      list(
        mark = "point",
        encoding = list(
          y = list(field = "g", type = "nominal"),
          x = list(field = "v", type = "quantitative")
        )
      ),
      list(
        mark = "point",
        encoding = list(
          y = list(field = "h", type = "nominal"),
          x = list(field = "v", type = "quantitative")
        )
      )
    )
  )
  expect_identical(top_down(spec_from_vegalite(two)), c("a", "b", "c", "d"))
  # a sort by another channel cannot be followed: reported, not reversed
  by_x <- vl
  by_x$encoding$y$sort <- "-x"
  expect_warning(back <- spec_from_vegalite(by_x), "sort of discrete y 'g'")
  expect_false(is.factor(back@data$g))
  # the scale's domain is the order from the top, as the y limits
  dom <- vl
  dom$encoding$y$scale <- list(domain = list("c", "a", "b", "d"))
  back <- spec_from_vegalite(dom)
  y <- Filter(function(s) identical(s$aesthetic, "y"), as_spec(back)$scales)
  expect_identical(y[[1]]$domain, c("d", "b", "a", "c"))
  expect_identical(top_down(back), c("c", "a", "b", "d"))
  # a null category keeps its band, on top, where Vega-Lite draws it
  nul <- vl
  nul$data$values[[2]]["g"] <- list(NULL)
  expect_identical(top_down(spec_from_vegalite(nul)), c("NA", "a", "c", "d"))
  # with a sort it is where Vega-Lite draws it: at the bottom of a
  # descending one, among the values a sort array or a null sort leaves to
  # the data's order
  nul$encoding$y$sort <- "descending"
  expect_identical(top_down(spec_from_vegalite(nul)), c("d", "c", "a", "NA"))
  nul$encoding$y["sort"] <- list(NULL)
  expect_identical(top_down(spec_from_vegalite(nul)), c("a", "NA", "c", "d"))
  nul$encoding$y$sort <- list("c")
  expect_identical(top_down(spec_from_vegalite(nul)), c("c", "a", "NA", "d"))
  nul$data$values <- nul$data$values[c(1, 3, 4, 2)]
  expect_identical(top_down(spec_from_vegalite(nul)), c("c", "a", "d", "NA"))
  # an independent y keeps each panel's own levels, top down
  free <- list(
    data = list(values = vals),
    facet = list(field = "f", type = "nominal"),
    spec = vl[c("mark", "encoding")],
    resolve = list(scale = list(y = "independent"))
  )
  expect_identical(
    top_down(spec_from_vegalite(free)),
    c("a", "b", "c", "d")
  )
  # a field on another channel too keeps that channel's order: the y
  # limits reverse instead
  coloured <- vl
  coloured$encoding$color <- list(field = "g", type = "nominal")
  back <- spec_from_vegalite(coloured)
  expect_false(is.factor(back@data$g))
  y <- Filter(function(s) identical(s$aesthetic, "y"), as_spec(back)$scales)
  expect_identical(y[[1]]$domain, c("d", "c", "b", "a"))
  # a reversed one, as the export writes it, keeps its order
  rev_y <- vl
  rev_y$encoding$y$scale <- list(reverse = TRUE)
  back <- spec_from_vegalite(rev_y)
  expect_false(is.factor(back@data$g))
  expect_identical(top_down(back), c("d", "c", "b", "a"))
})

test_that("a bar or area position exports as the stack of its value channel", {
  d <- data.frame(
    g = rep(c("a", "b"), each = 2),
    f = rep(c("u", "v"), 2),
    x = rep(1:2, each = 2),
    n = 1:4
  )
  bars <- function(position, ...) {
    vplot(d) |> mark_bar(x = g, y = n, fill = f, position = position, ...)
  }
  # a stack is Vega-Lite's default for grouped bars
  vl <- spec_to_vegalite(bars("stack"))
  expect_false("stack" %in% names(vl$encoding$y))
  # a fill stack normalises each stack to 1
  vl <- spec_to_vegalite(bars("fill"))
  expect_identical(vl$encoding$y$stack, "normalize")
  # overlapping bars do not stack
  vl <- spec_to_vegalite(bars("identity"))
  expect_true("stack" %in% names(vl$encoding$y))
  expect_null(vl$encoding$y$stack)
  expect_null(vl$encoding$xOffset)
  # dodged bars sit side by side in the band, in the fill's level order
  vl <- spec_to_vegalite(bars("dodge"))
  expect_true("stack" %in% names(vl$encoding$y))
  expect_null(vl$encoding$y$stack)
  expect_identical(vl$encoding$xOffset, list(field = "f", type = "nominal"))
  vl <- spec_to_vegalite(
    vplot(transform(d, f = factor(f, levels = c("v", "u")))) |>
      mark_bar(x = g, y = n, fill = f, position = "dodge")
  )
  expect_identical(vl$encoding$xOffset$sort, c("v", "u"))
  # a horizontal bar dodges on y
  vl <- spec_to_vegalite(
    vplot(d) |> mark_bar(y = g, x = n, fill = f, position = "dodge")
  )
  expect_null(vl$encoding$x$stack)
  expect_identical(vl$encoding$yOffset$field, "f")
  # a counted bar's stack is on its count, an area's on y
  vl <- spec_to_vegalite(
    vplot(d) |> mark_bar(x = g, fill = f, position = "fill")
  )
  expect_identical(
    vl$encoding$y,
    list(aggregate = "count", stack = "normalize")
  )
  vl <- spec_to_vegalite(
    vplot(d) |> mark_area(x = x, y = n, fill = f, position = "identity")
  )
  expect_true("stack" %in% names(vl$encoding$y))
  # ungrouped bars sharing a band overlap, where Vega-Lite would stack them
  vl <- spec_to_vegalite(vplot(d) |> mark_bar(x = g, y = n, position = "dodge"))
  expect_true("stack" %in% names(vl$encoding$y))
  expect_null(vl$encoding$y$stack)
  expect_null(vl$encoding$xOffset)
  # Vega-Lite offsets only on a discrete axis, and has no dodge width
  expect_warning(
    vl <- spec_to_vegalite(
      vplot(d) |> mark_bar(x = x, y = n, fill = f, position = "dodge")
    ),
    "position 'dodge'"
  )
  expect_null(vl$encoding$xOffset)
  expect_null(vl$encoding$y$stack)
  expect_warning(
    spec_to_vegalite(bars(position_dodge(width = 0.5))),
    "width"
  )
  # groups of another channel than the colour offset by it
  vl <- suppressWarnings(spec_to_vegalite(
    vplot(d) |> mark_bar(x = g, y = n, alpha = f, position = "dodge")
  ))
  expect_identical(vl$encoding$xOffset$field, "f")
  validate <- vegalite_validator()
  for (pos in c("stack", "fill", "identity", "dodge")) {
    expect_true(validate(spec_to_vegalite(bars(pos), json = TRUE)))
  }
})

test_that("a bar or area position imports from its stack and round-trips", {
  d <- data.frame(
    g = rep(c("a", "b"), each = 2),
    f = rep(c("u", "v"), 2),
    x = rep(1:2, each = 2),
    n = 1:4
  )
  plots <- list(
    stack = vplot(d) |> mark_bar(x = g, y = n, fill = f),
    fill = vplot(d) |> mark_bar(x = g, y = n, fill = f, position = "fill"),
    identity = vplot(d) |>
      mark_bar(x = g, y = n, fill = f, position = "identity"),
    dodge = vplot(d) |> mark_bar(x = g, y = n, fill = f, position = "dodge"),
    dodge = vplot(d) |> mark_bar(y = g, x = n, fill = f, position = "dodge"),
    fill = vplot(d) |> mark_area(x = x, y = n, fill = f, position = "fill"),
    identity = vplot(d) |>
      mark_area(x = x, y = n, fill = f, position = "identity")
  )
  for (i in seq_along(plots)) {
    vl <- spec_to_vegalite(plots[[i]])
    back <- expect_no_warning(spec_from_vegalite(vl))
    expect_identical(back@layers[[1]]@position, names(plots)[i])
    # the offset is the dodge, not a channel of its own
    expect_setequal(names(back@layers[[1]]@encoding), c("x", "y", "fill"))
    expect_identical(spec_to_vegalite(back), vl)
  }
  # Vega-Lite stacks grouped bars and areas with no stack, so they import
  # stacked; a stack Vega-Lite centres is reported
  vl <- list(
    data = list(values = list(list(g = "a", f = "u", n = 1))),
    mark = "bar",
    encoding = list(
      x = list(field = "g", type = "nominal"),
      y = list(field = "n", type = "quantitative", stack = "center"),
      color = list(field = "f", type = "nominal")
    )
  )
  expect_warning(back <- spec_from_vegalite(vl), "stack 'center'")
  expect_identical(back@layers[[1]]@position, "stack")
  vl$encoding$y$stack <- NULL
  expect_identical(spec_from_vegalite(vl)@layers[[1]]@position, "stack")
})

test_that("a counted bar chart round-trips through Vega-Lite", {
  for (p in list(
    vplot(mtcars) |> mark_bar(x = cyl),
    vplot(mtcars) |> mark_bar(y = cyl)
  )) {
    back <- spec_from_vegalite(spec_to_vegalite(p), data = mtcars)
    L <- back@layers[[1]]
    expect_identical(L@stat, "identity")
    expect_identical(names(L@encoding), names(p@layers[[1]]@encoding))
    expect_equal(d2_rects(back), d2_rects(p))
  }
  # a histogram's count still implies its bins
  h <- spec_from_vegalite(
    spec_to_vegalite(vplot(mtcars) |> mark_histogram(y = mpg)),
    data = mtcars
  )
  expect_identical(h@layers[[1]]@stat, "bin")
})

test_that("a Vega-Lite bar's orient imports as its orientation", {
  # two numeric axes: only `orient` says the bars run horizontal
  d <- data.frame(a = c(1, 2, 3), b = c(4, 6, 5))
  p <- vplot(d) |> mark_bar(x = b, y = a, orientation = "y")
  vl <- spec_to_vegalite(p)
  expect_identical(vl$mark$orient, "horizontal")
  back <- spec_from_vegalite(vl)
  expect_identical(back@layers[[1]]@stat_params$orientation, "y")
  expect_equal(d2_rects(back), d2_rects(p))
  expect_identical(spec_to_vegalite(back)$mark, vl$mark)
  # an explicit vertical orient keeps bars along a discrete y upright
  g <- data.frame(g = c("u", "v"), v = c(3, 4))
  back <- spec_from_vegalite(
    list(
      mark = list(type = "bar", orient = "vertical"),
      encoding = list(
        x = list(field = "v", type = "quantitative"),
        y = list(field = "g", type = "nominal")
      )
    ),
    data = g
  )
  expect_identical(back@layers[[1]]@stat_params$orientation, "x")
})

test_that("a Vega-Lite orient yields to an aggregate or pre-binned channel", {
  # Vega-Lite ignores `orient` when an aggregate on one axis (or a "binned"
  # field) fixes the direction, so the bars stay vertical here
  g <- data.frame(g = c("u", "v", "u"), w = c(1, 2, 3))
  counted <- list(
    mark = list(type = "bar", orient = "horizontal"),
    encoding = list(
      x = list(field = "g", type = "nominal"),
      y = list(aggregate = "count")
    )
  )
  back <- spec_from_vegalite(counted, data = g)
  expect_null(back@layers[[1]]@stat_params$orientation)
  expect_equal(d2_rects(back), d2_rects(vplot(g) |> mark_bar(x = g)))
  summed <- counted
  summed$encoding$y <- list(aggregate = "sum", field = "w")
  back <- spec_from_vegalite(summed, data = g)
  expect_null(back@layers[[1]]@stat_params$orientation)
  hist <- list(
    mark = list(type = "bar", orient = "horizontal"),
    encoding = list(
      x = list(field = "mpg", type = "quantitative", bin = TRUE),
      y = list(aggregate = "count")
    )
  )
  back <- spec_from_vegalite(hist, data = mtcars)
  expect_null(back@layers[[1]]@stat_params$orientation)
  # a pre-binned x fixes vertical bars too
  d <- data.frame(a = c(1, 2, 3), b = c(4, 6, 5))
  prebinned <- list(
    mark = list(type = "bar", orient = "horizontal"),
    encoding = list(
      x = list(field = "a", type = "quantitative", bin = "binned"),
      y = list(field = "b", type = "quantitative")
    )
  )
  back <- suppressWarnings(spec_from_vegalite(prebinned, data = d))
  expect_null(back@layers[[1]]@stat_params$orientation)
  # the mirror case: an aggregate on x makes the bars horizontal whatever
  # orient says
  mirrored <- list(
    mark = list(type = "bar", orient = "vertical"),
    encoding = list(
      y = list(field = "g", type = "nominal"),
      x = list(aggregate = "sum", field = "w")
    )
  )
  back <- spec_from_vegalite(mirrored, data = g)
  expect_false(identical(back@layers[[1]]@stat_params$orientation, "x"))
})

test_that("a weighted bar chart exports and imports a sum", {
  d <- data.frame(g = c("a", "b", "a"), w = c(1, 2, 3))
  p <- vplot(d) |> mark_bar(x = g, weight = w)
  expect_no_warning(vl <- spec_to_vegalite(p))
  expect_identical(vl$encoding$y, list(aggregate = "sum", field = "w"))
  back <- spec_from_vegalite(vl, data = d)
  expect_identical(names(back@layers[[1]]@encoding), c("x", "weight"))
  expect_equal(d2_rects(back), d2_rects(p))
})

test_that("a discrete y orders the levels of a layer's own data with the view's", {
  pts <- list(
    y = list(field = "a", type = "nominal"),
    x = list(field = "b", type = "quantitative")
  )
  vl <- list(
    data = list(values = list(list(a = "c", b = 1), list(a = "a", b = 2))),
    layer = list(
      list(mark = "point", encoding = pts),
      list(
        data = list(values = list(list(a = "b", b = 3), list(a = "e", b = 1))),
        mark = "point",
        encoding = pts
      )
    )
  )
  p <- expect_no_warning(spec_from_vegalite(vl))
  # top down a, b, c, e, as Vega-Lite 5 draws it
  expect_identical(build_panels(p)$scales$y$levels, c("e", "c", "b", "a"))
})

test_that("layers that sort a discrete y differently sort it ascending, reported", {
  y <- function(...) list(y = list(field = "a", type = "nominal", ...))
  x <- list(x = list(field = "b", type = "quantitative"))
  vl <- list(
    data = list(
      values = list(
        list(a = "c", b = 1),
        list(a = "a", b = 2),
        list(a = "d", b = 3)
      )
    ),
    layer = list(
      list(mark = "point", encoding = c(y(sort = "descending"), x)),
      list(mark = "tick", encoding = c(y(), x))
    )
  )
  y_levels <- function(vl) build_panels(spec_from_vegalite(vl))$scales$y$levels
  # (the orders below are the ones Vega-Lite 5 draws these specs in, top
  # down; vellumplot's levels run bottom up)
  expect_warning(
    expect_identical(y_levels(vl), c("d", "c", "a")),
    "conflicting sorts of discrete y 'a'"
  )
  vl$layer[[2]]$encoding <- c(y(sort = list("d", "a", "c")), x)
  expect_warning(
    expect_identical(y_levels(vl), c("d", "c", "a")),
    "conflicting sorts of discrete y 'a'"
  )
  # a sort given as "ascending" is the default, no conflict
  vl$layer[[1]]$encoding <- c(y(sort = "ascending"), x)
  vl$layer[[2]]$encoding <- c(y(), x)
  expect_no_warning(expect_identical(y_levels(vl), c("d", "c", "a")))
  # a null sort leaves the order to the other layer's
  vl$layer[[1]]$encoding <- c(y(sort = "descending"), x)
  vl$layer[[2]]$encoding <- c(
    list(y = list(field = "a", type = "nominal", sort = NULL)),
    x
  )
  expect_no_warning(expect_identical(y_levels(vl), c("a", "c", "d")))
})

test_that("a counting bar on a binned scale exports the scale's bins to Vega-Lite", {
  d <- data.frame(x = c(0.25, 1.3, 1.7, 2.2, 4.6, 4.8, 7.1, 9.9))
  p <- vplot(d) |> mark_bar(x = x) |> scale_x_binned()
  vl <- expect_no_warning(spec_to_vegalite(p))
  bin <- vl$encoding$x$bin
  built <- .build_panels(p)
  sc <- built$scales$x
  edges <- sort(unique(c(sc$data_range, sc$breaks)))
  expect_identical(bin$extent, range(edges))
  expect_equal(bin$step, diff(edges)[[1]])
  expect_false(bin$nice)
  expect_identical(vl$encoding$y$aggregate, "count")
  expect_true(vegalite_validator()(spec_to_vegalite(p, json = TRUE)))
  # a value on an inner edge counts in the bin below in vellumplot and the
  # bin above in Vega-Lite: reported
  d2 <- data.frame(x = c(d$x, edges[[2]]))
  expect_warning(
    spec_to_vegalite(vplot(d2) |> mark_bar(x = x) |> scale_x_binned()),
    "bar\\s+count\\s+bins\\s+closed\\s+on\\s+the\\s+right"
  )
})

test_that("a counting bar on free binned scales in facets reports its per-panel bins", {
  d <- data.frame(
    x = c(1.5, 3.2, 4.4, 7.7, 120.5, 151.3, 172.2, 188.1),
    g = rep(c("a", "b"), each = 4)
  )
  p <- vplot(d) |>
    mark_bar(x = x) |>
    scale_x_binned() |>
    facet_wrap(~g, scales = "free_x")
  expect_warning(
    vl <- spec_to_vegalite(p),
    "bar\\s+count\\s+bins\\s+\\(per\\s+facet\\s+panel\\)"
  )
  expect_true(isTRUE(vl$spec$encoding$x$bin))
  # a fixed scale shares its bins across the panels: no note
  fixed <- vplot(d) |> mark_bar(x = x) |> scale_x_binned() |> facet_wrap(~g)
  vl <- expect_no_warning(spec_to_vegalite(fixed))
  expect_false(is.null(vl$spec$encoding$x$bin$step))
})
