# Layout follow-ups III (sprint 140): tall wrapped x titles, axis titles
# wrapped in aligned compositions, secondary-axis ticks, the overrun warning
# of aspect-locked cells, nested legends in the band drops, legends that pack
# or go, an independent composition's figure legend, and side legends
# justified up or down.

l3_scene <- function(x) {
  msg <- character()
  s <- withCallingHandlers(
    suppressMessages(vellum::as_vellum_scene(x)),
    warning = function(w) {
      msg <<- c(msg, conditionMessage(w))
      invokeRestart("muffleWarning")
    }
  )
  attr(s, "l3_warnings") <- msg
  s
}

l3_ws <- function(s) attr(s, "l3_warnings")

l3_text <- function(s) {
  nodes <- utils::getFromNamespace(".resolved_nodes", "vellum")(s)
  tx <- nodes[nodes$kind == "text", , drop = FALSE]
  tx[!is.na(tx$label) & nzchar(tx$label), , drop = FALSE]
}

l3_panel <- function(s, name) {
  pn <- vellum::scene_model(s)$panels
  pn[pn$name == name, , drop = FALSE]
}

# text drawn past the page (px; 96 px to the inch)
l3_off_page <- function(s, w, h) {
  tx <- l3_text(s)
  tx$label[tx$x0 < -1 | tx$y0 < -1 | tx$x1 > w * 96 + 1 | tx$y1 > h * 96 + 1]
}

l3_mm <- function(px) px / 96 * 25.4

# --- x titles -----------------------------------------------------------------

test_that("a wrapped x title taller than the panels goes, with a warning (VP-365)", {
  long <- paste(
    rep(
      paste(
        "Gross horsepower of the engine measured at the flywheel under",
        "standard test conditions"
      ),
      4
    ),
    collapse = " "
  )
  p <- vplot(mtcars, width = 3, height = 3) |>
    mark_point(x = wt, y = mpg) |>
    labs(x = long)
  s <- l3_scene(p)
  expect_match(l3_ws(s), "left out the x-axis title", fixed = TRUE)
  expect_false(any(grepl("^Gross", l3_text(s)$label)))
  # the panel keeps its height (it shrank to a fifth of it before)
  pn <- l3_panel(s, "panel-1-1")
  expect_gt(l3_mm(pn$py1 - pn$py0), 40)
  # a title a few lines long still wraps under the panel (VP-277)
  short <- paste(
    "Gross horsepower of the engine measured at the flywheel under",
    "standard test conditions in the lab, in units of hp"
  )
  s <- l3_scene(labs(p, x = short))
  expect_length(l3_ws(s), 0L)
  t <- l3_text(s)
  expect_match(t$label[grepl("^Gross", t$label)], "\n")
})

test_that("an aligned composition cell wraps its x title (VP-366)", {
  para <- paste(
    "Gross horsepower of the engine measured at the flywheel under",
    "standard test conditions in the lab in units of hp"
  )
  base <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
  p <- hconcat(labs(base, x = para), base, base, width = 8, height = 4)
  s <- l3_scene(p)
  expect_length(l3_ws(s), 0L)
  expect_length(l3_off_page(s, 8, 4), 0L)
  t <- l3_text(s)
  t <- t[grepl("^Gross", t$label), ]
  expect_identical(nrow(t), 1L)
  expect_match(t$label, "\n")
  # under its own cell's panel, not its neighbour's
  pn <- l3_panel(s, "cell-1-panel-1-1")
  expect_lte(t$x1, pn$px1 + 1)
  # on a page too short for it, it goes from that cell alone
  p <- hconcat(
    labs(base, x = paste(rep(para, 4), collapse = " ")),
    labs(base, x = "Weight"),
    width = 5,
    height = 2.5
  )
  s <- l3_scene(p)
  expect_match(l3_ws(s), "cell x-axis title", fixed = TRUE)
  expect_true("Weight" %in% l3_text(s)$label)
  expect_false(any(grepl("^Gross", l3_text(s)$label)))
})

# --- secondary axes -----------------------------------------------------------

test_that("an aligned composition cell wraps its secondary y title (VP-359)", {
  para <- paste(
    "Miles per gallon measured on the highway in the standard driving",
    "cycle of the agency"
  )
  b2 <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg) |>
    scale_y_continuous(sec.axis = dup_axis(name = para))
  base <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
  # (tall enough for two or three lines with any font)
  s <- l3_scene(hconcat(b2, base, width = 8, height = 4.5))
  expect_length(l3_ws(s), 0L)
  expect_length(l3_off_page(s, 8, 4.5), 0L)
  t <- l3_text(s)
  t <- t[grepl("^Miles", t$label), ]
  expect_identical(nrow(t), 1L)
  expect_match(t$label, "\n")
})

test_that("secondary axes draw tick marks like the primary ones (VP-362, VP-308)", {
  p <- vplot(mtcars, width = 4, height = 3) |> mark_point(x = wt, y = mpg)
  ticks <- function(p) {
    s <- vellum::as_vellum_scene(p)
    pn <- l3_panel(s, "panel-1-1")
    svg <- vellum::scene_svg(s)
    pan <- regmatches(
      svg,
      regexpr('<g data-vellum-pan="panel-1-1">.*?<g data-vellum-id', svg)
    )
    d <- regmatches(
      pan,
      gregexpr('<g role="presentation"><path d="[^"]*"', pan)
    )[[1]]
    segs <- lapply(sub('.*d="', "", sub('"$', "", d)), function(x) {
      v <- as.numeric(strsplit(gsub("[ML]", " ", x), " +")[[1]][-1])
      matrix(v, ncol = 4, byrow = TRUE)
    })
    near <- function(a, b) abs(a - b) < 0.5
    c(
      top = sum(vapply(segs, function(m) any(near(m[, 2], pn$py0)), NA)),
      right = sum(vapply(segs, function(m) any(near(m[, 1], pn$px1)), NA))
    )
  }
  expect_equal(ticks(p), c(top = 0, right = 0))
  s2 <- p |>
    scale_x_continuous(sec.axis = dup_axis()) |>
    scale_y_continuous(sec.axis = dup_axis(labels = NULL))
  # (the ticks of a secondary axis without labels too, as ggplot2 draws them)
  expect_equal(ticks(s2), c(top = 1, right = 1))
  # a theme without ticks draws none there either
  expect_equal(
    ticks(theme(s2, axis.ticks = element_blank())),
    c(top = 0, right = 0)
  )
})

# --- warnings and measures ----------------------------------------------------

test_that("aspect-locked cells that skip their drops warn once (VP-363)", {
  d <- data.frame(x = c(0, 160), y = c(0, 8))
  a <- vplot(d) |>
    mark_point(x = x, y = y) |>
    coord_fixed() |>
    labs(y = "Value")
  s <- l3_scene(hconcat(a, a, width = 6, height = 3))
  expect_length(l3_ws(s), 1L)
  expect_match(l3_ws(s), "almost no room")
  expect_match(l3_ws(s), "would hardly grow them")
})

test_that("a nested composition is measured without the legend it collects (VP-364)", {
  d <- data.frame(x = 1:12, y = 1:12, f = factor(paste0("level", 1:12)))
  a <- vplot(d) |>
    mark_point(x = x, y = y, color = f) |>
    theme(legend.position = "bottom")
  inner <- vconcat(a, a, guides = "collect")
  p <- concat(
    inner,
    a,
    design = list(area(1, 1, 1, 1), area(1, 2, 1, 2)),
    width = 7,
    height = 5,
    guides = "collect"
  ) |>
    compose_annotation(title = "Figure title")
  s <- l3_scene(p)
  expect_length(l3_ws(s), 0L)
  expect_true("Figure title" %in% l3_text(s)$label)
})

test_that("an aligned cell's legend taller than its rows packs or goes (VP-364)", {
  d <- data.frame(
    x = 1:12,
    y = 1:12,
    f = factor(paste0("level", 1:3))[rep(1:3, 4)]
  )
  a <- vplot(d) |> mark_point(x = x, y = y, color = f)
  s <- l3_scene(vconcat(a, a, width = 4, height = 1.6, guides = "keep"))
  expect_match(l3_ws(s), "cell legends", fixed = TRUE)
  expect_false(any(grepl("^level", l3_text(s)$label)))
  # with the room for it, it stays in one column
  s <- l3_scene(vconcat(a, a, width = 4, height = 5, guides = "keep"))
  expect_length(l3_ws(s), 0L)
  t <- l3_text(s)
  expect_identical(sum(t$label == "level1"), 2L)
})

# --- legends ------------------------------------------------------------------

test_that("a legend split into key columns wider than the panels goes (VP-367)", {
  d <- data.frame(
    x = 1:12,
    y = 1:12,
    f = factor(paste0("category ", LETTERS[1:12]))
  )
  p <- vplot(d, width = 5, height = 1.5) |> mark_point(x = x, y = y, color = f)
  s <- l3_scene(p)
  expect_match(l3_ws(s), "left out the legend", fixed = TRUE)
  pn <- l3_panel(s, "panel-1-1")
  expect_gt(l3_mm(pn$px1 - pn$px0), 80)
  # one whose columns leave the panels the most of the width keeps them
  # (VP-339)
  s <- l3_scene(
    vplot(d, width = 6, height = 2) |> mark_point(x = x, y = y, color = f)
  )
  expect_length(l3_ws(s), 0L)
  expect_identical(sum(grepl("^category", l3_text(s)$label)), 12L)
})

test_that("an independent composition's figure legend goes when it overruns (VP-360)", {
  d <- data.frame(x = 1:150, y = 1:150, f = factor(sprintf("lev%03d", 1:150)))
  a <- vplot(d) |> mark_point(x = x, y = y, color = f)
  for (pos in c("right", "bottom")) {
    p <- concat(
      a,
      a,
      design = list(area(1, 1, 1, 1), area(1, 2, 1, 2)),
      guides = "collect",
      width = 6,
      height = 2.5
    ) |>
      theme(legend.position = pos)
    s <- l3_scene(p)
    expect_match(l3_ws(s), "figure legend", fixed = TRUE)
    expect_length(l3_off_page(s, 6, 2.5), 0L)
    expect_false(any(grepl("^lev", l3_text(s)$label)))
  }
  # a figure legend that fits wraps into columns and stays (VP-339)
  d <- data.frame(x = 1:36, y = 1:36, f = factor(sprintf("level%02d", 1:36)))
  a <- vplot(d) |> mark_point(x = x, y = y, color = f)
  s <- l3_scene(concat(
    a,
    a,
    design = list(area(1, 1, 1, 1), area(1, 2, 1, 2)),
    guides = "collect",
    width = 7,
    height = 3
  ))
  expect_length(l3_ws(s), 0L)
  expect_identical(sum(grepl("^level", l3_text(s)$label)), 36L)
})

test_that("a side legend honours a vertical legend.justification (VP-361)", {
  p <- vplot(mtcars, width = 5, height = 4) |>
    mark_point(x = wt, y = mpg, color = factor(cyl)) |>
    labs(title = "A title", color = "Cylinders")
  at <- function(j) {
    s <- l3_scene(theme(p, legend.justification = j))
    t <- l3_text(s)
    list(
      top = t$y0[t$label == "Cylinders"],
      bottom = t$y1[t$label == "8"],
      panel = l3_panel(s, "panel-1-1")
    )
  }
  top <- at("top")
  mid <- at("center")
  bot <- at("bottom")
  expect_lt(top$top, mid$top - 10)
  expect_gt(bot$bottom, mid$bottom + 10)
  # it keeps to the panels, clear of the title band (VP-284)
  expect_gte(top$top, top$panel$py0 - 1)
  expect_lte(bot$bottom, bot$panel$py1 + 1)
  expect_equal(at(c(0, 1))$top, top$top)
})
