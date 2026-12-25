#' @include classes.R coord.R compile-resolve.R print.R aes-registry.R
NULL

# ---------------------------------------------------------------------------
# The titles record: every axis / legend title of a plot, resolved once.
#
# A title is the user's `scale_*(name = )` if set (`NULL` blanks it), else its
# `labs()` entry, else the mapped expression of the first layer that maps it,
# else the aesthetic's name.
# An unmapped `y` on a bar chart reads "count", on a density "density".
# `.build_panels()` computes the record once and the scale trainers (so the
# axes and legends), the alt text and the lint summary all read it, so they
# cannot disagree about what a scale is called -- or, under `coord_flip()`, about which title sits on which axis.
# ---------------------------------------------------------------------------

# A single non-empty plain string, else NULL. A rich label stands in by its
# plain text (`.rich_plain()`): an vl_md() label's words without the markup, a
# vl_tex() label's formula read as Unicode text, not its TeX source.
.plain_title <- function(x) {
  if (.is_rich(x)) {
    x <- .rich_plain(x)
  }
  if (is.character(x) && length(x) == 1L && !is.na(x) && nzchar(x)) x else NULL
}

# The mapped expression of the first layer (in layer order) that maps
# `channel`, as text; NULL when no layer maps it. A `condition()` with a
# constant `if_true` maps nothing; a constant (`y = 1`) maps nothing either,
# but when no layer maps the channel it titles it by the aesthetic's name. An `annotate()` layer maps its own constant
# columns, which name no variable, so it never titles an axis or legend, even
# when it comes first.
.mapped_title <- function(spec, channel) {
  layers <- Filter(function(L) !isTRUE(L@annotation), spec@layers)
  constant <- FALSE
  for (layer in layers) {
    ch <- layer@encoding[[channel]]
    if (is.null(ch) || .cond_constant(ch, channel)) {
      next
    }
    # A constant (`mark_text(y = 1)`) names no variable: ggplot2 titles its
    # axis with the aesthetic's name, unless another layer maps one.
    if (is.atomic(rlang::quo_get_expr(ch@expr))) {
      constant <- TRUE
      next
    }
    return(.channel_label(ch))
  }
  # A position axis no layer maps directly is titled by its mapped range
  # channel (`xmin`, then `xmax`), as ggplot2 titles a horizontal ribbon or
  # interval by its `xmin`. A constant range end (`ymin = 0`)
  # maps no variable, so it names nothing.
  if (channel %in% c("x", "y")) {
    for (chan in paste0(channel, c("min", "max"))) {
      for (layer in layers) {
        ch <- layer@encoding[[chan]]
        if (
          !is.null(ch) &&
            !isTRUE(ch@after) &&
            length(all.vars(rlang::quo_get_expr(ch@expr))) > 0L
        ) {
          return(.channel_label(ch))
        }
      }
    }
  }
  if (constant) channel else NULL
}

# Does a mark_node_pie() layer train the fill scale on its wedge categories
# (no layer mapping fill)? Its legend then needs no default title.
.pie_fill <- function(spec) {
  any(vapply(
    spec@layers,
    function(L) identical(L@mark, "node_pie") && is.null(L@encoding$fill),
    logical(1)
  ))
}

# The labs() entry for `channel`, or NULL.
.labs_title <- function(spec, channel) spec@labels[[channel]]

# Does an unmapped position axis `aes` read "count"? True when a bar layer
# counts rows along it and no layer maps it: y for vertical bars, x for
# horizontal ones (a `mark_bar(y = )` with no x). From the resolved layers when
# the caller has them, else from the spec (a histogram or a y-less bar is a
# `"bar"` layer in both; an x-less one counts along x). A bin or count stat on
# another mark (`mark_freqpoly()`, `mark_text(stat = "count")`) counts too,
# along x when it is horizontal.
.counts_on <- function(spec, aes = "y", resolved = NULL) {
  mapped <- any(vapply(
    spec@layers,
    function(L) aes %in% names(L@encoding),
    logical(1)
  ))
  if (mapped) {
    return(FALSE)
  }
  counts_stat <- any(vapply(
    spec@layers,
    function(L) identical(.stat_count_axis(L), aes),
    logical(1)
  ))
  if (!is.null(resolved)) {
    return(.has_bar(resolved, aes) || counts_stat)
  }
  counts_stat ||
    any(vapply(
      spec@layers,
      function(L) {
        identical(L@mark, "bar") &&
          (identical(aes, "y") || "y" %in% names(L@encoding))
      },
      logical(1)
    ))
}

# Does a density stat (`mark_density()`, `mark_line(stat = "density")`)
# put its density on the unmapped position axis `aes`?
# y for a vertical density, x for one along y (an `orientation = "y"`, or a
# `y` with no `x`), as ggplot2 titles that axis "density".
.density_on <- function(spec, aes = "y") {
  mapped <- any(vapply(
    spec@layers,
    function(L) aes %in% names(L@encoding),
    logical(1)
  ))
  !mapped &&
    any(vapply(
      spec@layers,
      function(L) identical(.stat_density_axis(L), aes),
      logical(1)
    ))
}

# The axis a spec layer's density stat puts its density on, or NULL for any
# other layer.
.stat_density_axis <- function(layer) {
  if (
    !identical(layer@stat, "density") || !layer@mark %in% .STAT_ORIENT_MARKS
  ) {
    return(NULL)
  }
  o <- layer@stat_params$orientation
  if (length(o) != 1L || is.na(o)) {
    enc <- names(layer@encoding)
    o <- if ("y" %in% enc && !"x" %in% enc) "y" else "x"
  }
  if (identical(o, "y")) "x" else "y"
}

# Does `mark_ecdf()` put its cumulative proportion on the unmapped position
# axis `aes`, the one its layer does not map, as ggplot2 titles that axis
# "ecdf"?
.ecdf_on <- function(spec, aes = "y") {
  other <- if (identical(aes, "y")) "x" else "y"
  mapped <- any(vapply(
    spec@layers,
    function(L) aes %in% names(L@encoding),
    logical(1)
  ))
  !mapped &&
    any(vapply(
      spec@layers,
      function(L) {
        identical(L@stat, "ecdf") && other %in% names(L@encoding)
      },
      logical(1)
    ))
}

# The x and y titles of a layer that computes both positions from no x or y
# of its own: a quantile-quantile plot (`mark_qq()`: "theoretical" and
# "sample"), its line (`mark_qq_line()`) or a function (`mark_function()`:
# "x" and "y"). As in ggplot2, the last such layer names them. NULL when no
# layer does.
.stat_positions <- function(spec) {
  out <- NULL
  for (L in spec@layers) {
    if (isTRUE(L@annotation)) {
      next
    }
    if (identical(L@stat, "qq")) {
      out <- list(x = "theoretical", y = "sample")
    } else if (identical(L@stat, "qq_line") || identical(L@mark, "fun")) {
      out <- list(x = "x", y = "y")
    }
  }
  out
}

# The title of an unmapped position axis `aes` that a stat fills with its
# values: "count" for counts (`.counts_on()`), "density" for a density
# (`.density_on()`), "ecdf" for a cumulative distribution (`.ecdf_on()`),
# else NULL.
.stat_axis_title <- function(spec, aes, resolved = NULL) {
  if (.counts_on(spec, aes, resolved)) {
    "count"
  } else if (.density_on(spec, aes)) {
    "density"
  } else if (.ecdf_on(spec, aes)) {
    "ecdf"
  }
}

# The axis a spec layer's bin stat (`mark_histogram()`, `mark_freqpoly()`) or
# non-bar count stat (`mark_text(stat = "count")`) puts its counts on: x when
# it bins or counts along y (an explicit `orientation = "y"`, or a `y` with no
# `x`, `.bar_orient()`), else y; NULL for any other layer. A dot plot
# (`mark_dotplot()`) bins along x and puts its 0-1 "count" axis on y, as
# ggplot2's `geom_dotplot()` titles it.
.stat_count_axis <- function(layer) {
  if (identical(layer@stat, "dotplot")) {
    return("y")
  }
  bin <- identical(layer@stat, "bin")
  count <- identical(layer@stat, "count") &&
    layer@mark %in% setdiff(.STAT_ORIENT_MARKS, "bar")
  if (!bin && !count) {
    return(NULL)
  }
  o <- layer@stat_params$orientation
  if (length(o) != 1L || is.na(o)) {
    enc <- names(layer@encoding)
    o <- if ("y" %in% enc && !"x" %in% enc) "y" else "x"
  }
  if (identical(o, "y")) "x" else "y"
}

# Build the titles record for `spec`. `resolved` (the pooled resolved layers) is
# optional: `.build_panels()` passes it; `plot_alt()` on a bare spec does not.
# Returns a list:
#   title    -- per scale key, the title the axis/legend draws (may be rich)
#   default  -- per scale key, the title ignoring `scale_*(name = )` (what an
#               identity scale, which draws no guide, carries)
#   text     -- per scale key, a plain-text title for a description (a
#               guide's title first, as the guide draws it), or NULL when the
#               aesthetic is neither mapped nor named
#   named    -- per scale key, the title the user gave (`scale_*(name = )`,
#               else `labs()`), or NULL: no fallback to the mapped expression.
#               A bivariate legend titles its axes itself, so it only carries a
#               title the user asked for
#   flip     -- TRUE under coord_flip()
#   h, v     -- the scale key drawn on the horizontal / vertical axis
.plot_titles <- function(spec, resolved = NULL) {
  keys <- names(.AES_REGISTRY)
  stat_title <- list(
    x = .stat_axis_title(spec, "x", resolved),
    y = .stat_axis_title(spec, "y", resolved)
  )
  stat_xy <- .stat_positions(spec)
  default <- list()
  title <- list()
  text <- list()
  named <- list()
  for (key in keys) {
    # The channel whose labs() entry / mapped expression supplies the default
    # (edge width reads the `linewidth` channel). See .AES_REGISTRY.
    channel <- .AES_REGISTRY[[key]]$title
    lab <- .labs_title(spec, channel)
    mapped <- .mapped_title(spec, channel)
    fallback <- if (key %in% c("x", "y") && !is.null(stat_title[[key]])) {
      stat_title[[key]]
    } else if (is.null(mapped) && key == "fill" && .pie_fill(spec)) {
      NULL # the wedge categories name themselves
    } else if (is.null(mapped) && key %in% c("x", "y") && !is.null(stat_xy)) {
      stat_xy[[key]]
    } else if (is.null(mapped) && key %in% c("x", "y")) {
      # A position axis no data layer maps (a plot of annotations, rules at
      # constant positions, a map) has no title, as ggplot2 draws none;
      # `labs()` or the scale's `name` still titles it.
      NULL
    } else {
      mapped %||% channel
    }
    default[[key]] <- lab %||% fallback
    sc <- .scale_for(spec, key)
    name <- if (!is.null(sc)) sc@name else NULL
    title[key] <- list(name %||% default[[key]])
    named[key] <- list(name %||% lab)
    # A guide's own title (`guides(colour = guide_legend(title = ))`, or a
    # scale's `guide =`) is the one the legend or axis draws (`.apply_guide()`),
    # so the description names it too.
    gtitle <- if (!is.null(sc) && is.list(sc@guide)) sc@guide$title
    text[key] <- list(
      .plain_title(gtitle) %||%
        .plain_title(name) %||%
        .plain_title(lab) %||%
        mapped %||%
        (if (key %in% c("x", "y")) stat_title[[key]])
    )
  }
  flip <- identical(.coord_of(spec)@kind, "flip")
  structure(
    list(
      title = title,
      default = default,
      text = text,
      named = named,
      flip = flip,
      h = if (flip) "y" else "x",
      v = if (flip) "x" else "y"
    ),
    class = "vp_titles"
  )
}
