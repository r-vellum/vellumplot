#' @include classes.R
NULL

# ---------------------------------------------------------------------------
# The stat registry: one record per layer stat id (`LayerSpec@stat`), read by
# every consumer that needs to know what a stat computes and how -- the stat
# dispatch (`.apply_stat_xy()`), the non-finite input check, the weight
# check, the bin ranges, the messages that name a constructor, and every
# compile-side read of a stat parameter (`.stat_param()`), so a parameter's
# default is written here once: a spec read from JSON without the parameter
# computes with the same default the constructor gives it. Adding a stat means
# adding a record here; the consumers follow.
#
# Fields (one record per stat id):
#   id          the layer's stat id
#   compute     the computing function, `fn(L)`, returning the stat's
#               output data frame
#   fn          the constructor a message names for the stat, or NULL (see
#               `.stat_constructor()` for the stats several constructors share)
#   finite      the continuous inputs it reads: it computes only from finite
#               values, so a row whose input is infinite (or missing, for marks
#               whose missing rows are not removed up front) is left out
#   weighted    TRUE when it weights its rows by a `weight` (`.stat_weights()`),
#               as in ggplot2
#   scale_range TRUE when it lays its bins over the trained range of the
#               panel's position scales (`.stat_bin_ranges()`), as ggplot2's
#               `stat_bin()`, `stat_bin_2d()`, `stat_bindot()` and
#               `stat_bin_hex()` do from `scale$dimension()`; `stat_density()`
#               evaluates its curve over that range too
#   ggplot2     the ggplot2 names of the stat, accepted from code ported from
#               ggplot2 that names it (`mark_hex(stat = "binhex")`)
#   computed    the variables it computes, which `after_stat()` reads
#   params      its parameter schema: per parameter its `default` (NULL for a
#               parameter whose default depends on the data) and a `check`
#               (`fn(x, arg, call)`, aborting on an invalid value; NULL for
#               none), used by `.stat_param()` and by spec import
#   mark        the mark whose own stat it is, or NULL: that mark's layers
#               store the identity stat and compute this one
#               (`.mark_stat()`), and no layer names it (`.stat_names()`)
#   keeps_rows  TRUE when it keeps its input rows one to one and in order,
#               adding its columns to them (`.merge_kept_rows()`), so the
#               layer's positions, aesthetics and provenance stay as under
#               the identity stat
# ---------------------------------------------------------------------------

.stat_entry <- function(
  id,
  compute,
  fn = NULL,
  finite = NULL,
  weighted = FALSE,
  scale_range = FALSE,
  ggplot2 = NULL,
  computed = character(),
  params = list(),
  mark = NULL,
  keeps_rows = FALSE
) {
  list(
    id = id,
    compute = compute,
    fn = fn,
    finite = finite,
    weighted = weighted,
    scale_range = scale_range,
    ggplot2 = ggplot2,
    computed = computed,
    params = params,
    mark = mark,
    keeps_rows = keeps_rows
  )
}

# One parameter of a stat's schema.
.stat_param_entry <- function(default = NULL, check = NULL) {
  list(default = default, check = check)
}

# Parameter checks for the schemas, in the constructors' wording.
.param_count <- function(x, arg, call) .check_count(x, arg, call = call)
.param_count_or_null <- function(x, arg, call) {
  .check_count(x, arg, null_ok = TRUE, call = call)
}
.param_positive <- function(x, arg, call) .check_positive(x, arg, call = call)
.param_positive_or_null <- function(x, arg, call) {
  .check_positive(x, arg, null_ok = TRUE, call = call)
}
.param_prob <- function(x, arg, call) .check_prob(x, arg, call = call)
# one or two positive numbers (a 2-D density's bandwidth, per axis)
.param_positive_pair <- function(x, arg, call) {
  if (!is.numeric(x) || !length(x) %in% 1:2 || any(!is.finite(x) | x <= 0)) {
    cli::cli_abort(
      c(
        "{.arg {arg}} must be one or two positive numbers.",
        x = .stat_arg_got(x)
      ),
      call = call
    )
  }
  invisible(x)
}
.param_bw <- function(x, arg, call) .check_bw(x, call = call)
.param_flag <- function(x, arg, call) {
  if (!rlang::is_bool(x)) {
    cli::cli_abort(
      c("{.arg {arg}} must be `TRUE` or `FALSE`.", x = .stat_arg_got(x)),
      call = call
    )
  }
  invisible(x)
}
.param_number <- function(x, arg, call) {
  if (!is.numeric(x) || length(x) != 1L || !is.finite(x)) {
    cli::cli_abort(
      c("{.arg {arg}} must be a single number.", x = .stat_arg_got(x)),
      call = call
    )
  }
  invisible(x)
}
.param_choice <- function(values) {
  force(values)
  function(x, arg, call) {
    rlang::arg_match0(x, values, arg, error_call = call)
  }
}
.param_probs <- function(x, arg, call) {
  if (!is.numeric(x) || !length(x) || anyNA(x) || any(x <= 0 | x >= 1)) {
    cli::cli_abort(
      c(
        "{.arg {arg}} must be numbers between 0 and 1.",
        x = .stat_arg_got(x)
      ),
      call = call
    )
  }
  invisible(x)
}

# The kernel density parameters, shared by the density stat and by the
# distribution marks that estimate a density while they draw (violin,
# ridgeline, half-eye; `.density_param()`).
.DENSITY_PARAMS <- list(
  bw = .stat_param_entry("nrd0", .param_bw),
  adjust = .stat_param_entry(1, .param_positive),
  trim = .stat_param_entry(FALSE, .param_flag)
)

# The binning parameters of the bin stat (`.bin_params()`).
.BIN_PARAMS <- list(
  bins = .stat_param_entry(30L, .param_count),
  binwidth = .stat_param_entry(NULL, .param_positive_or_null),
  boundary = .stat_param_entry(NULL, .param_number),
  center = .stat_param_entry(NULL, .param_number),
  closed = .stat_param_entry("right", .param_choice(c("right", "left"))),
  pad = .stat_param_entry(FALSE, .param_flag)
)

# The registry is built on first use, when every computing function it holds
# is defined (they live in files collated after this one), and kept.
.stat_registry_cache <- new.env(parent = emptyenv())

.stat_registry <- function() {
  .stat_registry_cache$stats %||%
    (.stat_registry_cache$stats <- .build_stat_registry())
}

.build_stat_registry <- function() {
  stats <- list(
    .stat_entry(
      "count",
      compute = .stat_count,
      weighted = TRUE,
      computed = c("x", "y", "count", "prop", "density")
    ),
    .stat_entry(
      "sum",
      compute = .stat_sum,
      fn = "mark_count",
      weighted = TRUE,
      computed = c("x", "y", "n", "prop")
    ),
    .stat_entry(
      "signif",
      compute = .stat_signif,
      computed = c("x", "y", "ymin", "ymax"),
      params = list(
        step = .stat_param_entry(0.12, .param_number),
        label = .stat_param_entry("p")
      )
    ),
    .stat_entry(
      "series_label",
      compute = .stat_series_label,
      computed = c("x", "y", "group", "lab")
    ),
    .stat_entry(
      "outlier",
      compute = .stat_outlier,
      computed = c("x", "y", "label"),
      params = list(
        method = .stat_param_entry("iqr"),
        k = .stat_param_entry(1.5, .param_positive)
      )
    ),
    .stat_entry(
      "bin",
      compute = .stat_bin,
      fn = "mark_histogram",
      finite = "x",
      weighted = TRUE,
      scale_range = TRUE,
      computed = c(
        "x",
        "y",
        "count",
        "density",
        "ncount",
        "ndensity",
        "width",
        "xmin",
        "xmax"
      ),
      params = .BIN_PARAMS
    ),
    .stat_entry(
      "bin2d",
      compute = .stat_bin2d,
      fn = "mark_bin2d",
      finite = c("x", "y"),
      weighted = TRUE,
      scale_range = TRUE,
      ggplot2 = c("bin_2d", "bin2d"),
      computed = c(
        "x",
        "y",
        "count",
        "width",
        "height",
        "xmin",
        "xmax",
        "ymin",
        "ymax"
      ),
      params = list(
        bins = .stat_param_entry(30L, .param_count),
        binwidth = .stat_param_entry(NULL)
      )
    ),
    .stat_entry(
      "density_2d",
      compute = .stat_density_2d,
      fn = "mark_contour",
      finite = c("x", "y"),
      ggplot2 = c(
        "density2d",
        "contour",
        "contour_filled",
        "density_2d_filled"
      ),
      computed = c("x", "y", "level"),
      params = list(
        n = .stat_param_entry(100L, .param_count),
        h = .stat_param_entry(NULL, .param_positive_pair),
        adjust = .stat_param_entry(1, .param_positive_pair),
        contour_var = .stat_param_entry(
          "density",
          .param_choice(c("density", "ndensity", "count"))
        ),
        bins = .stat_param_entry(10L, .param_count),
        binwidth = .stat_param_entry(NULL, .param_positive_or_null)
      )
    ),
    .stat_entry(
      "hexbin",
      compute = .stat_hexbin,
      fn = "mark_hex",
      finite = c("x", "y"),
      weighted = TRUE,
      scale_range = TRUE,
      ggplot2 = c("binhex", "bin_hex"),
      computed = c("x", "y", "count", "width", "height"),
      params = list(bins = .stat_param_entry(30L, .param_count))
    ),
    .stat_entry(
      "density",
      compute = .stat_density,
      fn = "mark_density",
      finite = "x",
      weighted = TRUE,
      scale_range = TRUE,
      computed = c(
        "x",
        "y",
        "density",
        "count",
        "scaled",
        "ndensity",
        "wdensity",
        "n"
      ),
      params = .DENSITY_PARAMS
    ),
    .stat_entry(
      "aggregate",
      compute = .stat_aggregate,
      fn = "mark_summary",
      ggplot2 = "summary",
      computed = c("x", "y"),
      params = list(fun = .stat_param_entry("mean"))
    ),
    .stat_entry(
      "summary",
      compute = .stat_summary,
      fn = "mark_summary",
      computed = c("x", "y", "ymin", "ymax")
    ),
    .stat_entry(
      "smooth",
      compute = .stat_smooth,
      fn = "mark_smooth",
      finite = c("x", "y"),
      weighted = TRUE,
      computed = c("x", "y", "ymin", "ymax"),
      params = list(
        method = .stat_param_entry("auto"),
        method.args = .stat_param_entry(list()),
        se = .stat_param_entry(TRUE, .param_flag),
        level = .stat_param_entry(0.95, .param_prob),
        span = .stat_param_entry(0.75, .param_positive)
      )
    ),
    .stat_entry(
      "quantile",
      compute = .stat_quantile,
      fn = "mark_quantile",
      finite = c("x", "y"),
      weighted = TRUE,
      computed = c("x", "y", "quantile"),
      params = list(
        quantiles = .stat_param_entry(c(0.25, 0.5, 0.75), .param_probs)
      )
    ),
    .stat_entry(
      "ecdf",
      compute = .stat_ecdf,
      fn = "mark_ecdf",
      finite = "x",
      weighted = TRUE,
      computed = c("x", "y", "ecdf")
    ),
    .stat_entry(
      "qq",
      compute = .stat_qq,
      fn = "mark_qq",
      finite = "sample",
      computed = c("x", "y", "sample", "theoretical"),
      params = list(distribution = .stat_param_entry("qnorm"))
    ),
    .stat_entry(
      "qq_line",
      compute = .stat_qq_line,
      fn = "mark_qq_line",
      finite = "sample",
      computed = c("x", "y"),
      params = list(distribution = .stat_param_entry("qnorm"))
    ),
    .stat_entry(
      "dotplot",
      compute = .stat_dotplot,
      fn = "mark_dotplot",
      finite = "x",
      weighted = TRUE,
      scale_range = TRUE,
      ggplot2 = "bindot",
      computed = c("x", "y", "xmin", "xmax", "ymin", "ymax", "count"),
      params = list(
        binwidth = .stat_param_entry(NULL, .param_positive_or_null)
      )
    ),
    .stat_entry(
      "ellipse",
      compute = .stat_ellipse,
      fn = "mark_ellipse",
      finite = c("x", "y"),
      weighted = TRUE,
      computed = c("x", "y"),
      params = list(
        type = .stat_param_entry(
          "t",
          .param_choice(c("t", "norm", "euclid"))
        ),
        level = .stat_param_entry(0.95, .param_positive),
        segments = .stat_param_entry(51L, .param_count)
      )
    ),
    .stat_entry(
      "hull",
      compute = .stat_hull,
      fn = "mark_hull",
      finite = c("x", "y"),
      computed = c("x", "y"),
      params = list(expand = .stat_param_entry(0, .param_number))
    ),
    .stat_entry(
      "boxplot",
      compute = .stat_boxplot,
      fn = "mark_boxplot",
      weighted = TRUE,
      computed = c(
        "ymin",
        "lower",
        "middle",
        "upper",
        "ymax",
        "notchlower",
        "notchupper",
        "n",
        "relvarwidth",
        "outlier"
      ),
      mark = "boxplot",
      keeps_rows = TRUE
    ),
    .stat_entry(
      "ydensity",
      compute = .stat_ydensity,
      fn = "mark_violin",
      weighted = TRUE,
      computed = c(
        "density",
        "scaled",
        "ndensity",
        "count",
        "n",
        "violinwidth",
        "width"
      ),
      mark = "violin",
      keeps_rows = TRUE
    ),
    .stat_entry(
      "density_ridges",
      compute = .stat_density_ridges,
      fn = "mark_ridgeline",
      computed = c("density", "scaled", "ndensity", "count", "n"),
      mark = "ridgeline",
      keeps_rows = TRUE
    ),
    .stat_entry(
      "slab",
      compute = .stat_slab,
      fn = "mark_halfeye",
      computed = c("density", "scaled", "ndensity", "count", "n"),
      mark = "halfeye",
      keeps_rows = TRUE
    ),
    .stat_entry(
      "window",
      compute = .stat_window,
      computed = c("x", "y"),
      params = list(
        # the window length depends on the operation (`.stat_window()`)
        k = .stat_param_entry(NULL, .param_count_or_null),
        align = .stat_param_entry(
          "right",
          .param_choice(c("right", "center", "left"))
        ),
        partial = .stat_param_entry(TRUE, .param_flag)
      )
    )
  )
  stats::setNames(stats, vapply(stats, function(s) s$id, character(1)))
}

# The registry record of stat `id`, or NULL for `"identity"` and unknown
# stats.
.stat_spec <- function(id) {
  if (is.character(id) && length(id) == 1L && !is.na(id)) {
    .stat_registry()[[id]]
  }
}

# The stats a layer can name: "identity" and those in the registry that are
# not a mark's own (`mark`). A spec naming another is refused when it is read.
.stat_names <- function() {
  own <- vapply(.stat_registry(), function(s) !is.null(s$mark), logical(1))
  c("identity", names(.stat_registry())[!own])
}

# The stat mark `mark` computes under the identity stat its layers store (a
# box plot's summary), or NULL for a mark that has none.
.mark_stat <- function(mark) {
  for (s in .stat_registry()) {
    if (identical(s$mark, mark)) {
      return(s$id)
    }
  }
  NULL
}

# The value of stat parameter `name` for layer `L`: the layer's own, else the
# default of `stat`'s schema.
.stat_param <- function(L, name, stat = L$stat) {
  L$stat_params[[name]] %||% .stat_default(stat, name)
}

# The default of parameter `name` in `stat`'s schema.
.stat_default <- function(stat, name) {
  .stat_spec(stat)$params[[name]]$default
}

# The value of kernel density parameter `name` for a layer that estimates a
# density while it draws (a violin, ridgeline or half-eye).
.density_param <- function(L, name) {
  L$stat_params[[name]] %||%
    .DENSITY_MARK_DEFAULTS[[L$mark %||% ""]][[name]] %||%
    .DENSITY_PARAMS[[name]]$default
}

# The density parameters whose default differs for a mark: a violin is
# trimmed to its data range unless told otherwise, as ggplot2's
# `geom_violin()` is.
.DENSITY_MARK_DEFAULTS <- list(violin = list(trim = TRUE))
