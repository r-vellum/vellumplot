#' @include classes.R print.R
NULL

# ---------------------------------------------------------------------------
# Alt text: a screen-reader-usable prose description of a plot (WCAG 1.1.1).
#
# vellumplot is the *author* of the ecosystem's accessibility story: it turns the
# inspectable PlotSpec into an accessible name (the plot title) and a text
# alternative (this alt text), then hands both to vellum's scene title/desc at
# the compile seam (see .compile_plot / .compile_composition). vellum emits them
# as an accessible SVG (role="img" + <title>/<desc>) and a tagged PDF Figure.
#
# The alt text is either authored by the user (labs(alt=)) or generated here
# from the spec. Generation never compiles a scene, so it is cheap and cannot
# recurse through the compile seam that calls it. Axis and legend titles come
# from the titles record (.plot_titles): the seam hands over the one its panel
# build made; a bare plot_alt(spec) builds it from the spec. A dot plot's bin
# and stack counts come from the seam's panel build too, or from a panel build
# of its own in a bare plot_alt(spec).
# ---------------------------------------------------------------------------

# `phrase` with its indefinite article: "an" before a vowel sound ("an area
# chart", "an ECDF plot" -- an initialism whose first letter's name starts
# with a vowel sound), "a" elsewhere ("a Q-Q plot", "a heatmap"), and none
# for a plural ("significance brackets", "node labels").
.with_article <- function(phrase) {
  if (grepl("[^s]s$", phrase)) {
    return(phrase)
  }
  first <- sub("[^A-Za-z].*$", "", phrase)
  initialism <- nchar(first) > 1L && identical(first, toupper(first))
  vowel <- if (initialism) {
    grepl("^[AEFHILMNORSX]", first)
  } else {
    grepl("^[aeiouAEIOU]", phrase) && !grepl("^(uni|use|eu|one)", phrase)
  }
  paste(if (vowel) "an" else "a", phrase)
}

# "a", "a and b", "a, b, and c".
.oxford <- function(x) {
  n <- length(x)
  if (n <= 1L) {
    return(paste0(x, collapse = ""))
  }
  if (n == 2L) {
    return(paste(x, collapse = " and "))
  }
  paste0(paste(x[-n], collapse = ", "), ", and ", x[[n]])
}

# The faceting variables, as a readable "a and b" string, or NULL.
.alt_facet_vars <- function(f) {
  lab <- function(qs) .facet_var_labels(qs, " and ")
  if (identical(f@type, "wrap")) {
    lab(f@cols)
  } else {
    # A grid keeps rows and columns distinct so the alt text is unambiguous,
    # e.g. "rows a and c, columns b" rather than "a and c and b".
    rr <- lab(f@rows)
    cc <- lab(f@cols)
    parts <- c(
      if (!is.null(rr)) paste0("rows ", rr),
      if (!is.null(cc)) paste0("columns ", cc)
    )
    if (length(parts)) paste(parts, collapse = ", ") else NULL
  }
}

# The "Faceted by ..." sentence, or NULL when the plot is not faceted.
.alt_facet_sentence <- function(spec) {
  if (is.null(spec@facet)) {
    return(NULL)
  }
  vars <- tryCatch(.alt_facet_vars(spec@facet), error = function(e) NULL)
  if (!is.null(vars) && nzchar(vars)) paste0("Faceted by ", vars, ".") else NULL
}

# Build the automatic alt text from a PlotSpec: chart type, what is mapped to
# each axis / colour / size, the observation count, and any faceting. The titles
# come from the plot's titles record (.plot_titles), the same one the axes and
# legends draw from: the compile seam passes the record its panel build made;
# a bare `plot_alt(spec)` builds it from the spec alone.
.plot_alt_auto <- function(spec, titles = .plot_titles(spec), built = NULL) {
  marks <- vapply(spec@layers, function(L) L@mark, character(1))
  # a blank layer (`expand_limits()`) draws nothing to describe
  if (!length(marks) || all(marks == "blank")) {
    return("An empty plot with no layers.")
  }
  # a dot plot (`mark_dotplot()`) draws points, by its own stat
  dots <- vapply(spec@layers, function(L) identical(L@stat, "dotplot"), NA)
  drawn <- spec@layers[marks != "blank"]
  phrases <- unique(vapply(drawn, .layer_phrase, character(1)))
  s1 <- if (length(phrases) == 1L) {
    a <- .with_article(phrases)
    paste0(toupper(substr(a, 1, 1)), substr(a, 2, nchar(a)), ".")
  } else {
    paste0(
      "A plot combining ",
      .oxford(vapply(phrases, .with_article, character(1), USE.NAMES = FALSE)),
      "."
    )
  }

  col <- titles$text[["color"]]
  fill <- titles$text[["fill"]]
  sz <- titles$text[["size"]]
  # a lone fill reads as colour; a fill beside a different colour is named
  if (is.null(col)) {
    col <- fill
  }
  extras <- c(
    if (!is.null(col)) paste0("colour shows ", col),
    if (!is.null(fill) && !identical(fill, col)) paste0("fill shows ", fill),
    if (!is.null(sz)) paste0("size shows ", sz)
  )

  # A graph (from vgraph()) maps layout coordinates to x/y, so the "plots y
  # against x" phrasing is noise; report node/edge counts instead. Colour/size
  # encodings on a graph are still meaningful, so keep them.
  is_graph <- !is.null(spec@edge_data)
  if (is_graph) {
    nn <- tryCatch(nrow(spec@data), error = function(e) NULL)
    ne <- tryCatch(nrow(spec@edge_data), error = function(e) NULL)
    counts <- c(
      if (!is.null(nn)) paste0(nn, " node", if (nn != 1L) "s"),
      if (!is.null(ne)) paste0(ne, " edge", if (ne != 1L) "s")
    )
    s2 <- if (length(counts)) {
      body <- paste0("It has ", paste(counts, collapse = " and "))
      if (length(extras)) {
        body <- paste0(body, ", where ", paste(extras, collapse = " and "))
      }
      paste0(body, ".")
    }
    # Node count already stated ("N nodes"); skip the generic observation count.
    return(paste(
      c(s1, s2, if (!is.null(spec@facet)) .alt_facet_sentence(spec)),
      collapse = " "
    ))
  }

  # Under coord_flip() the x scale is drawn up the side and y along the bottom,
  # so the sentence names the scale on each *drawn* axis. An unmapped y on a bar
  # chart is the "count" axis the record already names.
  h <- titles$text[[titles$h]]
  v <- titles$text[[titles$v]]
  s2 <- NULL
  # A dot plot's vertical axis is a 0-1 "count" that means nothing: it
  # reads as the variable it bins and its stacks instead, when the dot plot
  # is the main layer -- the first one, or every one beside annotations (a
  # reference line drawn over the dots keeps the dot plot's sentence).
  # (the binned variable is x's, on the vertical axis under coord_flip())
  binned <- titles$text[["x"]]
  main <- !vapply(spec@layers, function(L) isTRUE(L@annotation), NA)
  dot_main <- any(dots) && (dots[1] || all(dots[main]))
  # A pie's or donut's axes are internal (its value stacked on y against the
  # single band `factor(1)`): it reads as the shares its slices show, named
  # by the fill, or a discrete colour, that tells them apart. Text and labels
  # drawn over the pie (its slices' values) do not make it another chart.
  pies <- vapply(spec@layers, function(L) isTRUE(L@stat_params$pie), NA)
  textual <- vapply(spec@layers, function(L) L@mark %in% c("text", "label"), NA)
  pie_main <- any(pies) && all(pies[main & !textual])
  if (pie_main) {
    slice <- titles$text[["fill"]] %||%
      (if (.alt_pie_colour_discrete(spec)) titles$text[["color"]])
    if (!is.null(slice)) {
      extras <- extras[extras != paste0("colour shows ", slice)]
      extras <- extras[extras != paste0("fill shows ", slice)]
    }
  }
  axis <- if (pie_main) {
    value <- titles$text[["y"]]
    paste0(
      "Its slices show ",
      if (!is.null(value)) paste0("the share of ", value) else "shares",
      if (!is.null(slice)) paste0(" for each ", slice)
    )
  } else if (dot_main && !is.null(binned)) {
    side <- if (identical(titles$h, "x")) "horizontal" else "vertical"
    .alt_dotplot_axis(spec, binned, side, built)
  } else if (!is.null(h) && !is.null(v)) {
    paste0("It plots ", v, " (vertical axis) against ", h, " (horizontal axis)")
  } else if (!is.null(h)) {
    paste0("It shows ", h, " on the horizontal axis")
  } else if (!is.null(v)) {
    paste0("It shows ", v, " on the vertical axis")
  }
  if (!is.null(axis)) {
    if (length(extras)) {
      axis <- paste0(axis, ", where ", paste(extras, collapse = " and "))
    }
    s2 <- paste0(axis, ".")
  }

  n <- tryCatch(nrow(spec@data), error = function(e) NULL)
  s3 <- if (!is.null(n) && !is.na(n) && n > 0) {
    paste0("Based on ", n, " observation", if (n != 1L) "s", ".")
  }

  s4 <- .alt_facet_sentence(spec)

  paste(c(s1, s2, s3, s4), collapse = " ")
}

# Does the first pie layer of `spec` that maps colour map it to a discrete
# variable (one that can name the slices)? FALSE when none maps it or the
# mapping cannot be evaluated.
.alt_pie_colour_discrete <- function(spec) {
  for (L in spec@layers) {
    ch <- L@encoding[["color"]]
    if (!isTRUE(L@stat_params$pie) || is.null(ch)) {
      next
    }
    v <- tryCatch(
      .eval_mapping(ch@expr, L@data %||% spec@data),
      error = function(e) NULL
    )
    return(
      !is.null(v) && !is.numeric(v) && !inherits(v, c("Date", "POSIXct"))
    )
  }
  FALSE
}

# The axis clause of a dot plot's alt text: the binned variable `h` on the
# axis `side` ("horizontal" or "vertical"), with its number of bins (summed
# over the panels of a faceted plot) and its tallest stack, read from
# the panel build `built` (`.build_panels()`; made here when not given). A
# build that fails leaves out the counts.
.alt_dotplot_axis <- function(spec, h, side, built = NULL) {
  built <- built %||%
    tryCatch(
      suppressWarnings(suppressMessages(.build_panels(spec))),
      error = function(e) NULL
    )
  layers <- unlist(
    lapply(built$panels, function(p) {
      Filter(function(L) identical(L$stat, "dotplot"), p$resolved)
    }),
    recursive = FALSE
  )
  bins <- sum(vapply(
    layers,
    function(L) length(unique(L$values$x)),
    integer(1)
  ))
  tallest <- max(
    0,
    unlist(lapply(layers, function(L) L$values$.stackpos + 0.5))
  )
  out <- paste0("It stacks dots binned by ", h, " (", side, " axis)")
  if (bins > 0 && tallest > 0) {
    out <- paste0(
      out,
      " in ",
      bins,
      " bin",
      if (bins != 1L) "s",
      if (length(built$panels) > 1L) " across the panels",
      ", the tallest stack ",
      tallest,
      " dot",
      if (tallest != 1) "s",
      " high"
    )
  }
  out
}

# The user-provided alt text (from labs(alt = ), or compose_annotation(alt = )
# on a composition) if it is a single non-empty
# string, else NULL. Shared by both plot_alt() branches.
.manual_alt <- function(x) {
  manual <- x@labels$alt
  if (
    !is.null(manual) &&
      is.character(manual) &&
      length(manual) == 1L &&
      nzchar(manual)
  ) {
    manual
  } else {
    NULL
  }
}

#' Text alternative (alt text) for a plot
#'
#' Returns the description used as the plot's text alternative for assistive
#' technology. If [labs()] (or, on a composition, [compose_annotation()]) set
#' an explicit `alt`, that string is returned verbatim; otherwise vellumplot generates a prose summary from the specification —
#' the chart type, what each axis / colour / size encodes, the number of
#' observations, and any faceting.
#'
#' [render_plot()] (and any compile through [vellum::as_vellum_scene()]) passes
#' this text to the scene's description, so the exported **SVG** carries it in
#' `<desc>` (with `role="img"`) and the exported **PDF** tags the chart as a
#' `Figure` whose `Alt` is this text. The plot **title** (from `labs(title=)`)
#' becomes the accessible name. See the *Accessibility* article.
#'
#' @param x A [PlotSpec] or a plot composition.
#' @return A single string.
#' @seealso [labs()], [vellum::vl_describe()]
#' @examples
#' p <- vplot(mtcars) |> mark_point(x = wt, y = mpg, color = hp)
#' plot_alt(p)
#' plot_alt(labs(p, alt = "Heavier cars get fewer miles per gallon."))
#' @export
plot_alt <- function(x) {
  .plot_alt(x)
}

# plot_alt() with an optional titles record: the compile seam passes the one its
# panel build already made, so the description and the drawn titles agree,
# and the build itself (`built`), which a dot plot's description counts its
# bins and stacks from.
.plot_alt <- function(x, titles = NULL, built = NULL) {
  is_spec <- S7::S7_inherits(x, PlotSpec)
  is_comp <- S7::S7_inherits(x, PlotComposition)
  if (!is_spec && !is_comp) {
    cli::cli_abort("{.arg x} must be a {.cls PlotSpec} or plot composition.")
  }
  manual <- .manual_alt(x)
  if (!is.null(manual)) {
    return(manual)
  }
  if (is_spec) {
    return(.plot_alt_auto(x, titles %||% .plot_titles(x), built))
  }
  n <- length(x@plots)
  paste0(
    "A composition of ",
    n,
    " plot",
    if (n != 1L) "s",
    " arranged in a ",
    x@nrow,
    " by ",
    x@ncol,
    " grid."
  )
}

# The accessible name (scene title): the labs() title as text (a rich title
# by its text, see `.plain_title()`), else NULL.
.alt_name <- function(labels) {
  .plain_title(labels$title)
}

# Best-effort alt text for the compile seam: never lets a description-generation
# problem break a render (returns NULL, i.e. no accessibility markup, on error).
.alt_desc_safe <- function(x, titles = NULL, built = NULL) {
  tryCatch(.plot_alt(x, titles, built), error = function(e) NULL)
}
