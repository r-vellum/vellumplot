# Layout safety net (R-15): a pairwise combination matrix over the layout and
# composition features, snapshotting each case twice.
#
# * Structure: the named-viewport tree, the grob ids each viewport holds, the
#   element-key prefixes the widget matches on, the lint scales, and any
#   warning or error. See `lm_svg_structure()` in helper-layout-matrix.R.
#   Normal-page cases share one snapshot on every system. Which rows a short
#   or narrow page drops depends on the text heights, so those cases keep a
#   snapshot per system (`_snaps/darwin/`, `_snaps/linux/`, the Linux one
#   taken from the ubuntu CI runner) and skip elsewhere.
# * Ink (macOS only): an md5 per case of the whole SVG. Every position
#   downstream of a text measurement depends on the system fonts, so the
#   hashes differ between a macOS machine and the Linux CI runner; they are
#   pinned on macOS and skipped elsewhere.
#
# The layout refactor (R-16 to R-20) must leave both snapshots unchanged,
# except for the cases a stage's absorbed board items fix. A diff here is a
# regression to explain, not a snapshot to accept. Cases whose current output
# is known to be wrong keep that output; `lm_known` names the board item.
#
# Combinations the package rejects are recorded as expected errors (the
# message is in the structure snapshot). The pairwise design leaves out the
# ones that are rejected or meaningless (see `lm_valid()`) so that every
# other pair is really drawn, and `lm_extra` adds the rejections back as
# single cases.

skip_on_cran()

lm_factors <- list(
  container = c(
    "single",
    "hconcat",
    "vconcat",
    "indep",
    "nested",
    "vtable",
    "as_mark"
  ),
  facet = c("none", "wrap", "grid"),
  legend = c("none", "right", "bottom", "inside", "collect", "nested_collect"),
  sec = c("none", "x", "y", "both"),
  coord = c("cartesian", "flip", "polar", "fixed", "sf"),
  marginal = c("none", "density"),
  inset = c("none", "panel", "plot"),
  xlab = c("short", "long"),
  page = c("normal", "short", "narrow"),
  titles = c("none", "titles", "tags"),
  interact = c("none", "keys", "selection", "tooltip"),
  anim = c("none", "states")
)

lm_comps <- c("hconcat", "vconcat", "indep", "nested")

# The level a vtable case takes for each factor (it varies only by page).
lm_default <- list(
  facet = 1L,
  legend = 2L,
  sec = 1L,
  coord = 1L,
  marginal = 1L,
  inset = 1L,
  xlab = 1L,
  titles = 1L,
  interact = 1L,
  anim = 1L
)

# Constraints on the pairwise design: TRUE unless an assigned pair of levels
# is meaningless or rejected (rejections come back through `lm_extra`).
lm_valid <- function(case) {
  is <- function(f, lv) !is.null(case[[f]]) && case[[f]] %in% lv
  isnt <- function(f, lv) !is.null(case[[f]]) && !case[[f]] %in% lv
  # collecting legends needs a composition; nested collect a nested one
  if (
    is("legend", c("collect", "nested_collect")) && isnt("container", lm_comps)
  ) {
    return(FALSE)
  }
  if (is("legend", "nested_collect") && isnt("container", "nested")) {
    return(FALSE)
  }
  # only a single plot animates
  if (is("anim", "states") && isnt("container", "single")) {
    return(FALSE)
  }
  # a plot drawn as a mark, or animated, is a PlotSpec; an inset is a
  # composition
  if (is("container", "as_mark") && isnt("inset", "none")) {
    return(FALSE)
  }
  if (is("anim", "states") && isnt("inset", "none")) {
    return(FALSE)
  }
  # secondary axes are rejected under flip and polar
  if (isnt("sec", "none") && is("coord", c("flip", "polar"))) {
    return(FALSE)
  }
  # marginals need one Cartesian panel and no secondary axis
  if (
    is("marginal", "density") &&
      (isnt("facet", "none") ||
        isnt("coord", "cartesian") ||
        isnt("sec", "none"))
  ) {
    return(FALSE)
  }
  # a vtable cannot join a composition and has none of the plot factors: it
  # only varies by page
  if (is("container", "vtable")) {
    for (f in setdiff(names(lm_factors), c("container", "page"))) {
      if (
        !is.null(case[[f]]) && case[[f]] != lm_factors[[f]][[lm_default[[f]]]]
      ) {
        return(FALSE)
      }
    }
  }
  TRUE
}

lm_cases <- lm_pairwise(lm_factors, lm_valid)

# Rejected combinations, kept as single cases so their messages are pinned.
lm_base <- list(
  container = "single",
  facet = "none",
  legend = "right",
  sec = "none",
  coord = "cartesian",
  marginal = "none",
  inset = "none",
  xlab = "short",
  page = "normal",
  titles = "none",
  interact = "none",
  anim = "none"
)
lm_extra <- lapply(
  list(
    list(container = "vtable_in_comp"),
    list(container = "hconcat", anim = "states"),
    list(inset = "panel", anim = "states"),
    list(container = "as_mark", inset = "panel"),
    list(sec = "x", coord = "flip"),
    list(sec = "y", coord = "polar"),
    list(marginal = "density", facet = "wrap"),
    list(marginal = "density", coord = "polar"),
    list(marginal = "density", sec = "x")
  ),
  function(x) utils::modifyList(lm_base, x)
)

lm_case_label <- function(case) {
  paste(names(case), unlist(case), sep = "=", collapse = " ")
}

# Board items whose current output is known to be wrong in a case. The
# snapshot keeps today's output, and the case's snapshot names the item, so
# the stage that fixes it knows which diffs to expect. Some items show in the
# structure snapshot (VP-244, VP-245, VP-246, VP-254, and NEW-1); the others
# show only in the ink (an SVG hash) and in a rendered picture.
#
# VP-242 (`.mark_ctx` keeps the last compile's state) is not visible in any
# one case's output; the memo below renders each case once, in order.
#
# NEW-1 and NEW-2 were found while building this matrix and are not on the
# board yet (see the R-15 PR):
# * NEW-1: a plot drawn as a mark (`annotate("grob", grob = <PlotSpec>)`)
#   uses unscoped viewport names ("plot", "panel-1-1", "axis-x-3", ...) that
#   repeat the host plot's names, and unscoped keys.
# * NEW-2: aligned cells with a secondary x axis and long labels wrap both
#   label rows without the 50% cap, squashing the panel to a sliver, or (left
#   column of a nested composition) neither wrap nor thin and overprint.
lm_known <- function(case) {
  comp <- case$container %in% lm_comps
  # cell 1 is laid out on the shared grid only when every cell can be
  aligned <- case$container %in%
    c("hconcat", "vconcat", "nested") &&
    case$facet == "none" &&
    case$coord %in% c("cartesian", "flip") &&
    case$inset == "none"
  indep <- case$container == "indep" || (comp && !aligned)
  long_neighbours <- case$xlab == "long" &&
    (case$facet != "none" ||
      case$container %in% c("hconcat", "indep", "nested"))
  ids <- c(
    "VP-237: thinned x labels collide with neighbouring panels or cells" = long_neighbours,
    "VP-238: the inset (title and x title) is not laid out on its box" = case$inset !=
      "none",
    "VP-239: a too-narrow page is not handled" = case$page == "narrow",
    "VP-239: a bottom legend is never dropped on a short page" = case$page ==
      "short" &&
      case$legend == "bottom",
    "VP-240: the independent layout drops cell rows before the figure title" = indep &&
      case$page == "short",
    "VP-244: each nested composition names its collected legend 'legend'" = case$legend ==
      "nested_collect",
    "VP-245: marginals vanish in aligned cells" = case$marginal == "density" &&
      case$container %in% c("hconcat", "vconcat", "nested") &&
      case$inset == "none",
    "VP-246: the inset wrapper viewport 'inset-1' is not scoped by cell" = comp &&
      case$inset != "none",
    "VP-249: secondary x labels never thin" = case$sec %in%
      c("x", "both") &&
      case$xlab == "long",
    "VP-254: a composition carries no lint scales" = comp ||
      case$inset != "none",
    "NEW-1: a plot drawn as a mark has unscoped viewport names and keys" = case$container ==
      "as_mark",
    "NEW-2: long labels on aligned cells with a secondary x axis" = aligned &&
      case$sec %in% c("x", "both") &&
      case$xlab == "long"
  )
  names(ids)[ids]
}

lm_data <- function() {
  d <- mtcars
  d$model <- rownames(mtcars)
  d$cyl_f <- factor(d$cyl)
  d
}

lm_sf_data <- function() {
  nc <- sf::st_read(system.file("shape/nc.shp", package = "sf"), quiet = TRUE)
  nc <- nc[1:24, ]
  nc$grp <- rep(c("a", "b", "c"), length.out = nrow(nc))
  nc$half <- rep(c("north", "south"), each = 12)
  nc
}

# The plot that carries the case's plot-level factors. Cell 1 (`cell =
# TRUE`) takes all of them; the other cells of a composition (`cell =
# FALSE`, with other `x`/`y` columns) take the coord, secondary axes, labels,
# legend position and interactivity, but no facets, titles, marginals or
# animation, so a faceted or polar cell 1 makes the composition fall back to
# the independent layout.
lm_plot <- function(case, x = "wt", y = "mpg", cell = TRUE) {
  page <- lm_page(case)
  inter <- switch(
    case$interact,
    none = list(),
    keys = list(data_id = quote(model)),
    tooltip = list(tooltip = quote(model)),
    selection = list(color = quote(condition("pick", cyl_f, "grey80")))
  )
  if (identical(case$coord, "sf")) {
    nc <- lm_sf_data()
    inter <- lapply(inter, function(e) {
      if (identical(e, quote(model))) quote(NAME) else e
    })
    if (case$interact == "selection") {
      inter <- list(fill = quote(condition("pick", grp, "grey80")))
    }
    aes <- utils::modifyList(list(fill = quote(grp)), inter)
    p <- do.call(
      mark_sf,
      c(list(vplot(nc, width = page[1], height = page[2])), aes)
    )
  } else {
    aes <- utils::modifyList(
      list(x = as.name(x), y = as.name(y), color = quote(cyl_f)),
      inter
    )
    p <- do.call(
      mark_point,
      c(list(vplot(lm_data(), width = page[1], height = page[2])), aes)
    )
  }
  xs <- list()
  ys <- list()
  if (case$xlab == "long") {
    xs$labels <- function(b) paste("a long tick label", b)
  }
  if (case$sec %in% c("x", "both")) {
    # long secondary labels too, so they could thin (VP-249)
    xs$sec.axis <- sec_axis(
      ~ . * 2,
      name = "twice",
      labels = if (case$xlab == "long") {
        function(b) paste("a long tick label", b)
      }
    )
  }
  if (case$sec %in% c("y", "both")) {
    ys$sec.axis <- dup_axis()
  }
  if (length(xs)) {
    p <- do.call(scale_x_continuous, c(list(p), xs))
  }
  if (length(ys)) {
    p <- do.call(scale_y_continuous, c(list(p), ys))
  }
  p <- switch(
    case$coord,
    cartesian = p,
    sf = p,
    flip = coord_flip(p),
    polar = coord_polar(p),
    fixed = coord_fixed(p)
  )
  if (cell) {
    fv <- if (identical(case$coord, "sf")) c("grp", "half") else c("gear", "am")
    p <- switch(
      case$facet,
      none = p,
      wrap = facet_wrap(p, stats::as.formula(paste0("~", fv[1]))),
      grid = facet_grid(p, stats::as.formula(paste(fv[2], "~", fv[1])))
    )
  }
  p <- switch(
    case$legend,
    none = theme(p, legend.position = "none"),
    bottom = theme(p, legend.position = "bottom"),
    inside = theme(p, legend.position = "inside"),
    p
  )
  if (
    cell &&
      case$titles == "titles" &&
      case$container %in% c("single", "as_mark")
  ) {
    p <- labs(
      p,
      title = "A title",
      subtitle = "A subtitle",
      caption = "A caption"
    )
  }
  if (
    cell && case$titles == "tags" && case$container %in% c("single", "as_mark")
  ) {
    p <- labs(p, tag = "A")
  }
  if (cell && case$marginal == "density") {
    p <- add_marginal(p, type = "density")
  }
  if (case$interact == "selection") {
    p <- select_point(p, "pick")
  }
  if (cell && case$anim == "states") {
    p <- if (identical(case$coord, "sf")) {
      transition_states(p, grp)
    } else {
      transition_states(p, gear)
    }
  }
  p
}

lm_inset_plot <- function() {
  vplot(mtcars, width = 2, height = 1.5) |>
    mark_histogram(x = mpg, bins = 8) |>
    labs(title = "Inset", x = "mpg")
}

lm_table <- function() {
  df <- data.frame(name = c("a", "b", "c"), mean = c(3.1, 5.4, 2.2))
  df$trend <- list(c(1, 3, 2, 5), c(2, 2, 4, 3), c(5, 4, 4, 1))
  vtable(df, spark = list(trend = "line"))
}

# Build the object a case renders: a PlotSpec, a composition, or an
# animation.
lm_build <- function(case) {
  p <- lm_plot(case)
  if (case$inset != "none") {
    p <- inset(p, lm_inset_plot(), align_to = case$inset)
  }
  obj <- lm_container(case, p)
  if (case$anim == "states") {
    obj <- animate(obj, nframes = 3, fps = 3)
  }
  obj
}

lm_container <- function(case, p) {
  if (case$container == "single") {
    return(p)
  }
  if (case$container == "vtable") {
    return(lm_table())
  }
  if (case$container == "as_mark") {
    page <- c(p@width, p@height)
    host <- vplot(
      data.frame(x = c(0, 10), y = c(0, 10)),
      width = page[1],
      height = page[2]
    ) |>
      mark_point(x = x, y = y) |>
      annotate("grob", x = 5, y = 5, grob = p, width = 90, height = 60)
    if (case$titles == "titles") {
      host <- labs(host, title = "Host title")
    }
    return(host)
  }
  q <- lm_plot(case, x = "hp", y = "qsec", cell = FALSE)
  # "collect": the outer composition collects; "nested_collect": each inner
  # composition of the nested container collects its own and the outer one
  # keeps them (VP-244)
  collect <- if (case$legend == "collect") "collect" else "keep"
  comp <- switch(
    case$container,
    hconcat = hconcat(p, q, guides = collect),
    vconcat = vconcat(p, q, guides = collect),
    indep = concat(
      p,
      q,
      design = list(area(1, 1, 1, 1), area(1, 2, 1, 2)),
      guides = collect
    ),
    nested = {
      inner <- if (case$legend == "nested_collect") "collect" else "keep"
      hconcat(
        vconcat(p, q, guides = inner),
        vconcat(
          lm_plot(case, x = "disp", y = "drat", cell = FALSE),
          lm_plot(case, x = "qsec", y = "hp", cell = FALSE),
          guides = inner
        ),
        guides = collect
      )
    },
    vtable_in_comp = vconcat(p, lm_table(), guides = collect)
  )
  if (case$titles == "titles") {
    comp <- compose_annotation(
      comp,
      title = "A title",
      subtitle = "A subtitle",
      caption = "A caption"
    )
  } else if (case$titles == "tags") {
    comp <- compose_annotation(comp, tag_levels = "A")
  }
  comp
}

# Render a case: one or more SVG strings (an animation gives its first and
# last frame), the lint-scale summary the scene carries for the grammar lint
# rules, the warnings, or the error. Memoised so the structure and ink tests
# render each case once.
lm_memo <- new.env(parent = emptyenv())

lm_page <- function(case) {
  switch(case$page, normal = c(6, 4), short = c(6, 1.4), narrow = c(1.8, 4))
}

lm_render <- function(id, case) {
  if (!is.null(lm_memo[[id]])) {
    return(lm_memo[[id]])
  }
  warns <- character()
  lint <- NULL
  svgs <- withCallingHandlers(
    tryCatch(
      {
        set.seed(1)
        obj <- lm_build(case)
        if (inherits(obj, "vellumplot::vellum_animation")) {
          lint <- attr(obj@scenes[[1]], "vellumplot_lint_scales", exact = TRUE)
          vapply(
            c(1L, 3L),
            function(k) {
              f <- tempfile(fileext = ".svg")
              on.exit(unlink(f))
              anim_frame(f, obj, frame = k)
              paste(readLines(f, warn = FALSE), collapse = "\n")
            },
            character(1)
          )
        } else {
          # as plot_svg(obj, width, height), keeping the scene for its
          # lint-scale summary
          page <- lm_page(case)
          obj <- S7::set_props(obj, width = page[1], height = page[2])
          scene <- vellum::as_vellum_scene(obj)
          lint <- attr(scene, "vellumplot_lint_scales", exact = TRUE)
          vellum::scene_svg(scene)
        }
      },
      error = function(e) structure(conditionMessage(e), class = "lm_error")
    ),
    warning = function(w) {
      warns[[length(warns) + 1L]] <<- conditionMessage(w)
      invokeRestart("muffleWarning")
    },
    message = function(m) invokeRestart("muffleMessage")
  )
  res <- list(svgs = svgs, lint = lint, warnings = unique(warns))
  lm_memo[[id]] <- res
  res
}

lm_structure_lines <- function(res) {
  out <- character()
  if (length(res$warnings)) {
    out <- c(out, paste("warning:", cli::ansi_strip(res$warnings)))
  }
  if (inherits(res$svgs, "lm_error")) {
    return(c(out, paste("EXPECTED ERROR:", cli::ansi_strip(unclass(res$svgs)))))
  }
  frames <- if (length(res$svgs) > 1L) c(1L, 3L)
  for (k in seq_along(res$svgs)) {
    if (length(frames)) {
      out <- c(out, paste0("-- frame ", frames[[k]]))
    }
    out <- c(out, lm_svg_structure(res$svgs[[k]]))
  }
  lint <- vapply(res$lint, function(sc) length(sc$levels), integer(1))
  c(
    out,
    paste(
      "lint scales:",
      if (length(lint)) {
        paste0(names(lint), "(", lint, ")", collapse = " ")
      } else {
        "none"
      }
    )
  )
}

lm_os <- function() {
  switch(Sys.info()[["sysname"]], Darwin = "darwin", Linux = "linux", NULL)
}

lm_all <- c(
  lapply(seq_len(nrow(lm_cases)), function(i) as.list(lm_cases[i, ])),
  lm_extra
)
lm_ids <- sprintf("case %02d", seq_along(lm_all))

for (i in seq_along(lm_all)) {
  local({
    case <- lm_all[[i]]
    id <- lm_ids[[i]]
    test_that(paste0(id, ": ", lm_case_label(case)), {
      if (case$coord == "sf") {
        skip_if_not_installed("sf")
      }
      res <- lm_render(id, case)
      known <- if (!inherits(res$svgs, "lm_error")) lm_known(case)
      lines <- c(
        lm_case_label(case),
        if (length(known)) paste("known wrong:", known),
        lm_structure_lines(res)
      )
      if (case$page == "normal") {
        expect_snapshot(cat(lines, sep = "\n"))
      } else {
        # which rows a short or narrow page drops depends on the text
        # heights, so these snapshots are kept per system
        os <- lm_os()
        skip_if(
          is.null(os),
          "overrun drops depend on font metrics; pinned for macOS and Linux only"
        )
        expect_snapshot(cat(lines, sep = "\n"), variant = os)
      }
    })
  })
}

test_that("ink: an SVG hash per case (macOS only)", {
  skip_if(
    nzchar(Sys.getenv("CI")),
    "SVG hashes depend on the system fonts; they are pinned on a local macOS run, not on CI"
  )
  skip_if_not(
    identical(Sys.info()[["sysname"]], "Darwin"),
    "SVG hashes depend on the system fonts; they are pinned on macOS only"
  )
  skip_if_not_installed("sf")
  hashes <- vapply(
    seq_along(lm_all),
    function(i) {
      res <- lm_render(lm_ids[[i]], lm_all[[i]])
      if (inherits(res$svgs, "lm_error")) {
        return("error")
      }
      paste(vapply(res$svgs, lm_svg_hash, character(1)), collapse = " ")
    },
    character(1)
  )
  expect_snapshot(cat(paste(lm_ids, hashes), sep = "\n"), variant = "darwin")
})
