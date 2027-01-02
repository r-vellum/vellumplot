# vtable(): a data frame laid out as text + sparkline columns.

mkdf <- function() {
  df <- data.frame(name = c("A", "B", "C"), mean = c(3.1, 5.4, 2.2))
  df$trend <- list(1:8, c(2, 1, 3, 5, 4), c(9, 7, 8, 6))
  df
}

test_that("vtable() builds a VTable with text + spark column descriptors", {
  vt <- vtable(mkdf(), spark = list(trend = "line"))
  expect_s3_class(vt, "vellumplot::VTable")
  expect_equal(vt@n, 3)
  kinds <- vapply(vt@descs, function(d) d$kind, character(1))
  expect_identical(unname(kinds), c("text", "text", "spark"))
  # spark cells are per-row sparkline PlotSpecs
  expect_length(vt@descs$trend$cells, 3L)
  expect_s3_class(vt@descs$trend$cells[[1]], "vellumplot::PlotSpec")
})

test_that("the spark spec accepts a type string or a builder function", {
  vt1 <- vtable(mkdf(), spark = list(trend = "bar"))
  expect_identical(
    vt1@descs$trend$cells[[1]]@layers[[1]]@stat_params$type,
    "bar"
  )
  vt2 <- vtable(
    mkdf(),
    spark = list(trend = function(v) vsparkline(v, type = "winloss"))
  )
  expect_identical(
    vt2@descs$trend$cells[[1]]@layers[[1]]@stat_params$type,
    "winloss"
  )
})

test_that("vtable() validates its inputs", {
  expect_error(vtable(1:3), "must be a data frame")
  expect_error(vtable(mkdf(), cols = c("name", "nope")), "Unknown column")
  # a spark spec on a non-list column is an error
  expect_error(
    vtable(mkdf(), spark = list(mean = "line")),
    "must be a list-column"
  )
})

test_that("text columns default to right-align for numeric, left otherwise", {
  vt <- vtable(mkdf())
  al <- vapply(vt@descs, function(d) d$align, character(1))
  expect_identical(al[["name"]], "left")
  expect_identical(al[["mean"]], "right")
})

test_that("a vtable renders (and render_plot accepts it)", {
  set.seed(1)
  df <- data.frame(metric = c("x", "y"), val = c(10, 20))
  df$trend <- list(cumsum(rnorm(15)), cumsum(rnorm(15)))
  df$vol <- list(rpois(12, 5), rpois(12, 5))
  vt <- vtable(df, spark = list(trend = "line", vol = "bar"))
  expect_no_error(vellum::as_vellum_scene(vt))
  expect_renders(vt)
})

test_that(".fmt_col formats numeric, date, and character", {
  expect_equal(vellumplot:::.fmt_col(c(1, 22.5)), c("1", "22.5"))
  expect_type(vellumplot:::.fmt_col(as.Date("2020-01-01")), "character")
  expect_identical(vellumplot:::.fmt_col(c("a", "b")), c("a", "b"))
})

# Too-short sparkline series ----------------------------------------------
test_that("vtable renders a blank cell for a too-short sparkline series", {
  d <- data.frame(g = c("a", "b"))
  d$s <- list(c(1, 2, 3, 2), numeric(0)) # second series is empty
  expect_no_error(as_vellum_scene(vtable(d, spark = "s")))
})

# Theme -------------------------------------------------------------------

test_that("vtable() draws in its theme's background, text and rule colours", {
  df <- mkdf()
  pal <- function(vt) {
    vellumplot:::.vtable_colours(vellumplot:::.vtable_full_theme(vt))
  }
  # the default theme keeps the table as it was: grey15 on white, grey60 rule
  expect_identical(
    pal(vtable(df))[c("bg", "text", "rule")],
    list(bg = "white", text = "grey15", rule = "grey60")
  )
  expect_null(pal(vtable(df))$geom)
  cy <- pal(vtable(df) |> theme_cyberpunk())
  expect_identical(cy$bg, "#0d0f18")
  expect_identical(cy$text, vellumplot:::.col_mix("#c7d0f0", "#0d0f18", 0.15))
  expect_identical(cy$rule, vellumplot:::.col_mix("#c7d0f0", "#0d0f18", 0.6))
  # a theme that draws an axis line underlines the header in its colour
  expect_identical(pal(vtable(df) |> theme_classic())$rule, "black")
  # a deferred theme() tweak on the default theme
  tw <- pal(
    vtable(df) |>
      theme(
        text = element_text(colour = "navy"),
        plot.background = element_rect(fill = "ivory")
      )
  )
  expect_identical(tw$bg, "ivory")
  expect_identical(tw$text, vellumplot:::.col_mix("navy", "ivory", 0.15))
  # an axis line without a colour leaves the rule to the text colour's mix
  na_line <- pal(
    vtable(df) |>
      theme_classic() |>
      theme(axis.line = element_line(colour = NA))
  )
  expect_identical(na_line$rule, "grey60")
  expect_error(theme_dark(1), "vtable")
})

test_that("a themed vtable draws its text, rule and sparklines in the theme's colours", {
  df <- mkdf()
  sc <- vellum::as_vellum_scene(
    vtable(df, spark = list(trend = "line")) |> theme_cyberpunk()
  )
  svg <- vellum::vl_scene_svg(sc)
  expect_match(svg, "#0d0f18", ignore.case = TRUE)
  expect_match(
    svg,
    tolower(vellumplot:::.col_mix("#c7d0f0", "#0d0f18", 0.15)),
    ignore.case = TRUE
  )
  # the sparkline line takes the theme's ink, not the default grey30
  expect_false(grepl("#4d4d4d", svg, ignore.case = TRUE))
  # a sparkline that sets its own mark colours keeps them
  own <- vtable(
    df,
    spark = list(
      trend = function(v) {
        vsparkline(v) |> theme(geom = element_geom(ink = "red"))
      }
    )
  ) |>
    theme_cyberpunk()
  expect_true(vellumplot:::.theme_sets_geom(own@descs$trend$cells[[1]]@theme))
  expect_no_error(vellum::as_vellum_scene(own))
})

test_that("summary() of a table reports its shape and how each column draws", {
  df <- data.frame(name = c("A", "B", "C"), mean = c(3.1, 5.4, 2.2))
  df$trend <- list(1:5, 3, c(2, 4, 1))
  df$streak <- list(c(1, -1, 1), c(-1, 1), c(1, 1))
  vt <- vtable(
    df,
    spark = list(
      trend = "line",
      streak = function(v) vsparkline(v, type = "winloss")
    ),
    align = list(name = "centre")
  )
  expect_snapshot(summary(vt))
  expect_snapshot(summary(
    vtable(head(mtcars[1:3]), header = FALSE) |> theme_dark()
  ))
  expect_invisible(out <- suppressMessages(summary(vt)))
  expect_identical(out, vt)
})

test_that("summary() of a table reports a custom spark cell as a plot", {
  df <- data.frame(name = c("A", "B"))
  df$cols <- list(1:4, 4:1)
  df$empty <- list(1:3, 3:1)
  vt <- vtable(
    df,
    spark = list(
      cols = function(v) {
        vplot(data.frame(i = seq_along(v), v = v)) |> mark_point(x = i, y = v)
      },
      empty = function(v) vplot(data.frame(v = v))
    )
  )
  out <- cli::cli_fmt(summary(vt))
  expect_true(any(grepl("cols: sparkline (plot)", out, fixed = TRUE)))
  expect_true(any(grepl("empty: sparkline (plot)", out, fixed = TRUE)))
  expect_false(any(grepl("(line)", out, fixed = TRUE)))
})
