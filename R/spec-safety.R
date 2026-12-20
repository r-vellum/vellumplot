#' @include classes.R
NULL

# ---------------------------------------------------------------------------
# The allowlist for untrusted specs.
#
# A spec read from JSON (`spec_from_json()`, `spec_from_vegalite()`, the MCP
# tools) carries R code as text: channel expressions, facet variables,
# formulas, and function names in parameters. An LLM agent writes these specs
# and may itself have been steered by injected text, so the reader checks each
# piece before anything is parsed into a quosure, evaluated or looked up:
#
#   * an expression may only be built from constants, data columns (or stat
#     variables inside `after_stat()`), arithmetic, comparison and logical
#     operators, and a fixed set of pure functions (`.SAFE_CALLS`);
#   * a function given by name (`fun = "mean"`, `distribution = "qnorm"`)
#     must be on `.SAFE_FUN_NAMES`;
#   * an expression that passes is evaluated in a sandbox environment that
#     holds only the allowed functions (`.spec_sandbox()`), so a name the
#     data does not hold cannot reach the global environment either.
#
# `trusted = TRUE` on the readers skips all of it, for specs the user wrote.
# A spec built in R (`vplot() |> mark_point(x = log(wt))`) is code the user
# ran and never comes here.
# ---------------------------------------------------------------------------

# Operators and parentheses an expression may use.
.SAFE_OPERATORS <- c(
  "+",
  "-",
  "*",
  "/",
  "^",
  "%%",
  "%/%",
  "==",
  "!=",
  "<",
  ">",
  "<=",
  ">=",
  "&",
  "|",
  "!",
  "&&",
  "||",
  "%in%",
  "("
)

# Pure functions an expression may call: none takes a function argument,
# reads or writes files or the environment, or evaluates code.
.SAFE_FUNCTIONS <- c(
  # math
  "abs",
  "sqrt",
  "exp",
  "expm1",
  "log",
  "log2",
  "log10",
  "log1p",
  "round",
  "signif",
  "floor",
  "ceiling",
  "trunc",
  "sign",
  "sin",
  "cos",
  "tan",
  "asin",
  "acos",
  "atan",
  "atan2",
  "sinh",
  "cosh",
  "tanh",
  "pmin",
  "pmax",
  # summaries
  "min",
  "max",
  "sum",
  "prod",
  "mean",
  "median",
  "range",
  "sd",
  "var",
  "length",
  "seq_along",
  "cumsum",
  "cumprod",
  "cummin",
  "cummax",
  "rank",
  "rev",
  # types and categories
  "c",
  "factor",
  "as.factor",
  "ordered",
  "as.ordered",
  "levels",
  "as.character",
  "as.numeric",
  "as.double",
  "as.integer",
  "as.logical",
  "as.Date",
  "interaction",
  "cut",
  "ifelse",
  "is.na",
  "is.finite",
  "xor",
  "I",
  # text
  "paste",
  "paste0",
  "sprintf",
  "format",
  "nchar",
  "toupper",
  "tolower",
  "substr",
  "substring",
  "trimws",
  "startsWith",
  "endsWith",
  # stages
  "after_stat"
)

.SAFE_CALLS <- c(.SAFE_OPERATORS, .SAFE_FUNCTIONS)

# A formula additionally builds model terms: `~`, interactions, and the
# basis functions model formulas commonly use.
.SAFE_FORMULA_CALLS <- c("~", ":", "poly", "ns", "bs", "s", "te", "ti")

# Namespaced basis functions a formula may name in full. The reader drops the
# namespace (`splines::ns(x, 3)` is read as `ns(x, 3)`) and binds the bare
# name to that function, so `::` itself is never evaluated.
.SAFE_NS_CALLS <- c(
  "splines::ns",
  "splines::bs",
  "mgcv::s",
  "mgcv::te",
  "mgcv::ti"
)

# Calls whose extra arguments set a size: a number of intervals, basis
# functions or characters. Those arguments must be literals no larger than
# `.MAX_SIZE_ARG`, so a spec cannot ask for a billion of them, and
# `interaction()` may combine only a few variables, as the number of its
# levels is their product.
.SIZE_CALLS <- c("cut", "ns", "bs", "poly", "s", "te", "ti", "format")
.MAX_SIZE_ARG <- 1e4
.MAX_INTERACTION <- 4L

# Caps on the numeric settings that set how much a stat computes: grid points
# (`n`), bins, neighbours (`k`) and breaks (a count, or as many values). A
# number among the arguments passed on to a function (`method.args`,
# `fun.args`, `args`, `params`, `control$maxit` among them) is capped at
# `.MAX_SIZE_ARG`.
.MAX_SIZE_PARAMS <- c(n = 1e5, bins = 1e5, k = 1e4, breaks = 1e4)

# The most breaks or labels a scale or secondary axis may list. Each one is
# a tick, a grid line and a shaped label, a few milliseconds apiece, so
# 10,000 of them take tens of seconds to draw and 1,000 a few seconds. No
# axis or legend stays readable with more than 1,000.
.MAX_SCALE_VALUES <- 1e3

# Symbols that are constants rather than data.
.SAFE_SYMBOLS <- c(
  "pi",
  "T",
  "F",
  "Inf",
  "NaN",
  "LETTERS",
  "letters",
  "month.abb",
  "month.name"
)

# Functions a parameter may name as text: the summaries a stat applies
# (`fun`, `fun.min`, `fun.max`, `fun.data`), distributions
# (`distribution`), tests (`mark_signif(method = )`) and the curve of
# `mark_function()`.
.SAFE_FUN_NAMES <- c(
  .SAFE_FUNCTIONS,
  "mad",
  "IQR",
  "quantile",
  "mean_se",
  "mean_cl_normal",
  "mean_sdl",
  "median_hilow",
  as.vector(outer(
    c("d", "p", "q"),
    c(
      "norm",
      "unif",
      "exp",
      "t",
      "chisq",
      "f",
      "lnorm",
      "gamma",
      "beta",
      "weibull",
      "logis",
      "cauchy",
      "binom",
      "pois",
      "geom",
      "nbinom"
    ),
    paste0
  )),
  "t.test",
  "wilcox.test",
  "var.test",
  "ks.test",
  "kruskal.test"
)

# Parameters whose text value is looked up as a function.
.FUN_NAME_PARAMS <- c("fun", "fun.min", "fun.max", "fun.data", "distribution")

# Parameters holding extra arguments passed on to a model, summary or
# layout function (`mark_smooth(method.args = )`, `mark_summary(fun.args = )`,
# `mark_function(args = )`, `mark_edge_bundle(params = )`).
.FUN_ARG_PARAMS <- c("method.args", "fun.args", "args", "params")

# The text values an argument in `.FUN_ARG_PARAMS` may take, by argument
# name. A model function resolves some of them by name (`glm()` calls
# `get()` on a `family`, `model.frame()` on an `na.action`), from a frame
# that sees this package's internals, so a text value is accepted only from
# this list and every other text value is refused.
.SAFE_ARG_OPTIONS <- list(
  family = c(
    "gaussian",
    "binomial",
    "poisson",
    "Gamma",
    "inverse.gaussian",
    "quasi",
    "quasibinomial",
    "quasipoisson",
    "symmetric"
  ),
  na.action = c("na.omit", "na.exclude", "na.fail", "na.pass"),
  method = c(
    "REML",
    "ML",
    "GCV.Cp",
    "P-REML",
    "P-ML",
    "fREML",
    "br",
    "fn",
    "pfn",
    "sfn",
    "fnc",
    "conquer",
    "ppro",
    "lasso"
  ),
  surface = c("interpolate", "direct"),
  statistics = c("approximate", "exact", "none")
)

# The keys each record of a spec may hold. A reader that looks a key up
# with `$` matches a longer name by its prefix (`rec$fun` finds `funX`),
# so a key outside these lists is refused rather than left for a partial
# match to pick up.
.SPEC_RECORD_KEYS <- list(
  layer = c(
    "mark",
    "encoding",
    "params",
    "stat",
    "stat_params",
    "position",
    "blend",
    "z",
    "effects",
    "interactivity"
  ),
  channel = c("field", "expr", "type", "after_stat", "condition"),
  condition = c("selection", "empty", "if_false"),
  facet = c(
    "type",
    "rows",
    "cols",
    "row_names",
    "col_names",
    "ncol",
    "nrow",
    "labeller",
    "space"
  )
)

# The constant settings a layer's `params` may hold beyond the names
# every mark takes through `...` (`.MARK_ARGS`): the ones a constructor sets
# itself.
.CONST_PARAM_KEYS <- c(
  "slope",
  "intercept",
  "fun",
  "n",
  "args",
  "gap",
  "sort",
  "link_color",
  "direction",
  "label",
  "type",
  "lighten",
  "inner_radius",
  "flow",
  "show_values",
  "orientation",
  "root_label",
  "nudge_x",
  "nudge_y",
  # the hidden data column a per-row nudge is kept in (`.tie_row_nudges()`)
  "nudge_x_col",
  "nudge_y_col",
  "parse",
  "hjust",
  "interpolate",
  "flow_color",
  "node_width",
  "node_gap",
  "venn",
  "rows",
  "flip",
  "pad",
  "border_color",
  "text_color",
  "label_padding",
  "label_radius"
)

# The type each of those settings must have in an untrusted spec, so a value
# of the wrong type is refused with the field named rather than failing when
# the plot is drawn. `fun`, `args` and `n` are checked as functions, their
# arguments and sizes; `venn` is geometry the reader never builds from text.
.CONST_PARAM_TYPES <- c(
  slope = "numbers",
  intercept = "numbers",
  nudge_x = "numbers",
  nudge_y = "numbers",
  gap = "number",
  lighten = "number",
  inner_radius = "number",
  node_width = "number",
  node_gap = "number",
  label_padding = "number",
  label_radius = "number",
  pad = "number",
  rows = "number",
  show_values = "flag",
  root_label = "flag",
  parse = "flag",
  interpolate = "flag",
  flip = "flag",
  sort = "string",
  nudge_x_col = "nudge column",
  nudge_y_col = "nudge column",
  link_color = "string",
  direction = "string",
  flow = "string",
  flow_color = "string",
  type = "string",
  orientation = "string or NA",
  hjust = "numbers or strings",
  border_color = "colours",
  text_color = "string",
  label = "flag, numbers or strings"
)

# The settings a layer's `stat_params` may hold: every stat and geometry
# setting a constructor stores there, and the arguments of the
# `position_*()` objects, which are merged in.
.STAT_PARAM_KEYS <- c(
  # bins, densities and contours
  "bins",
  "binwidth",
  "breaks",
  "boundary",
  "center",
  "closed",
  "bw",
  "adjust",
  "trim",
  "n",
  "h",
  "contour_var",
  "filled",
  "scale",
  # models and summaries
  "method",
  "formula",
  "span",
  "se",
  "level",
  "method.args",
  "quantiles",
  "distribution",
  "fun",
  "fun.data",
  "fun.min",
  "fun.max",
  "fun.args",
  "k",
  "comparisons",
  "label",
  "step",
  "tip_length",
  # windows
  "op",
  "align",
  "partial",
  # geometry
  "orientation",
  "auto",
  "seed",
  "repel",
  "pie",
  "varwidth",
  "width",
  "height",
  "point",
  "type",
  "segments",
  "expand",
  "direction",
  "sides",
  "length",
  "curvature",
  "angle",
  "ncp",
  "sort",
  "arrow",
  "routing",
  "elbow_at",
  "elbow_axis",
  "gradient",
  "params",
  "root_xy",
  "weight",
  "width_range",
  "color",
  "fill",
  "alpha",
  "size",
  "linewidth",
  "weights",
  "categories",
  "inner",
  "na_value",
  "merge",
  # datashade, sparkline and annotation layers
  "colors",
  "how",
  "clip",
  "spread",
  "points",
  "point_color",
  "baseline",
  "win_color",
  "loss_color",
  "point_size",
  "distance",
  "unit",
  "units",
  "position",
  "pad",
  "text_size",
  "rotation",
  "text",
  "grob",
  "halign",
  "valign",
  # position_*() settings, as the position objects name them
  "dodge_width",
  "dodge_preserve",
  "dodge2_padding",
  "position_reverse",
  "stack_vjust",
  "jitter_width",
  "jitter_height",
  "sina_width",
  "nudge_x",
  "nudge_y"
)

# Is `name` a transform an untrusted spec may name? `scales::as.transform()`
# looks a name up as `transform_<name>` (or `<name>_trans`) along the search
# path, the global environment included, and calls what it finds, so an
# untrusted name must be one of vellumplot's own transforms or a function
# of the scales namespace itself.
.is_safe_trans_name <- function(name) {
  if (!rlang::is_string(name) || !nzchar(name)) {
    return(FALSE)
  }
  if (name %in% names(.TRANSFORMS)) {
    return(TRUE)
  }
  ns <- asNamespace("scales")
  for (f in c(paste0("transform_", name), paste0(name, "_trans"))) {
    if (exists(f, envir = ns, mode = "function", inherits = FALSE)) {
      return(TRUE)
    }
  }
  FALSE
}

# Refuse a transform name of an untrusted spec at `where` that is not a
# scales (or vellumplot) transform (`.is_safe_trans_name()`).
.check_safe_trans_name <- function(name, where) {
  if (is.null(name) || .is_safe_trans_name(name)) {
    return(invisible())
  }
  shown <- if (rlang::is_string(name)) paste0("`", name, "`") else "it"
  .unsafe_spec(
    where,
    paste0(
      shown,
      " is not a known transform; name one of the scales package, such as \"log10\" or \"sqrt\"."
    )
  )
}

# Raise the classed refusal. `where` names the spec field (as a path into the
# spec), `what` the offending piece.
.unsafe_spec <- function(where, what, call = NULL) {
  cli::cli_abort(
    c(
      "Refusing to evaluate {.field {where}} in an untrusted spec.",
      "x" = "{what}",
      "i" = paste(
        "A spec read from JSON may only use data columns, constants,",
        "operators and a fixed set of pure functions."
      ),
      "i" = "If you wrote this spec yourself, read it with {.code trusted = TRUE}."
    ),
    class = "vellumplot_unsafe_spec",
    field = where,
    call = call
  )
}

# Is `e` a small literal? A single number (a count) must be at most
# `.MAX_SIZE_ARG`; a `c()` of several values lists values (break points,
# knots), so its length is capped instead and each element need only be a
# constant (`-Inf` included). A name is never one: a data column could hold
# any size.
.is_small_literal <- function(e, value = FALSE) {
  if (is.atomic(e) && length(e) <= 1L) {
    return(value || !is.numeric(e) || is.na(e) || abs(e) <= .MAX_SIZE_ARG)
  }
  if (is.symbol(e)) {
    return(value && as.character(e) %in% c("Inf", "NaN", "pi"))
  }
  if (!is.call(e) || !is.symbol(e[[1]])) {
    return(FALSE)
  }
  name <- as.character(e[[1]])
  args <- as.list(e)[-1]
  if (name %in% c("-", "+") && length(args) == 1L) {
    return(.is_small_literal(args[[1]], value))
  }
  if (!identical(name, "c")) {
    return(FALSE)
  }
  if (length(args) == 1L) {
    return(.is_small_literal(args[[1]], value))
  }
  length(args) <= .MAX_SIZE_ARG &&
    all(vapply(args, .is_small_literal, logical(1), value = TRUE))
}

# Check a parsed expression against the allowlist. `columns` are the data's
# column names (NULL when the spec has no data: any name is then left to the
# sandbox, which holds none). Inside `after_stat()`, or for a whole channel
# marked `after_stat`, any name may be a stat variable. A `formula` may also
# use model terms and the `.` placeholder.
.check_safe_expr <- function(
  e,
  where,
  columns = NULL,
  stat = FALSE,
  formula = FALSE
) {
  allowed <- c(.SAFE_CALLS, if (formula) .SAFE_FORMULA_CALLS)
  walk <- function(e, stat) {
    if (is.null(e) || (is.atomic(e) && length(e) <= 1L)) {
      return(invisible())
    }
    if (is.symbol(e)) {
      nm <- as.character(e)
      ok <- !nzchar(nm) ||
        nm %in% .SAFE_SYMBOLS ||
        (formula && nm %in% c(".", "x", "y")) ||
        stat ||
        is.null(columns) ||
        nm %in% columns
      if (!ok) {
        .unsafe_spec(
          where,
          paste0("`", nm, "` is not a column of the data.")
        )
      }
      return(invisible())
    }
    if (!is.call(e)) {
      .unsafe_spec(where, "it is not a plain expression.")
    }
    fn <- e[[1]]
    if (is.call(fn)) {
      name <- paste(deparse(fn), collapse = " ")
      if (!(formula && name %in% .SAFE_NS_CALLS)) {
        .unsafe_spec(where, paste0("`", name, "` is not an allowed function."))
      }
      name <- as.character(fn[[3]])
    } else if (!is.symbol(fn)) {
      .unsafe_spec(where, "it is not a plain expression.")
    } else {
      name <- as.character(fn)
      # the `.data` pronoun reads a column by name
      if (name %in% c("$", "[[")) {
        key <- if (length(e) == 3L) e[[3]]
        if (
          identical(e[[2]], quote(.data)) &&
            (is.symbol(key) || (is.character(key) && length(key) == 1L))
        ) {
          return(walk(rlang::sym(as.character(key)), stat))
        }
        .unsafe_spec(where, paste0("`", name, "` may only read `.data`."))
      }
      if (!name %in% allowed) {
        .unsafe_spec(
          where,
          paste0("`", name, "()` is not an allowed function.")
        )
      }
      if (identical(name, "after_stat")) {
        stat <- TRUE
      }
    }
    args <- as.list(e)[-1]
    if (name %in% .SIZE_CALLS) {
      nms <- names(args) %||% rep("", length(args))
      for (i in seq_along(args)[-1]) {
        # `s()`, `te()` and `ti()` take further covariates unnamed; every
        # other argument after the first sets an option or a size
        covariate <- name %in%
          c("s", "te", "ti") &&
          !nzchar(nms[[i]]) &&
          is.symbol(args[[i]])
        if (!covariate && !.is_small_literal(args[[i]])) {
          .unsafe_spec(
            where,
            paste0(
              "the arguments of `",
              name,
              "()` after the first must be literal values, each number at most ",
              format(.MAX_SIZE_ARG, scientific = FALSE),
              "."
            )
          )
        }
      }
    }
    if (identical(name, "interaction") && length(args) > .MAX_INTERACTION) {
      .unsafe_spec(
        where,
        paste0(
          "`interaction()` may combine at most ",
          .MAX_INTERACTION,
          " variables."
        )
      )
    }
    for (arg in args) {
      walk(arg, stat)
    }
    invisible()
  }
  walk(e, stat)
}

# Parse `text` from field `where` and check it; a parse failure is reported
# as the refusal too, so no partial evaluation happens. A `formula` must be a
# `~` call.
.parse_safe_expr <- function(text, where, formula = FALSE, ...) {
  if (!is.character(text) || length(text) != 1L || is.na(text)) {
    .unsafe_spec(where, "it must be a single string.")
  }
  e <- tryCatch(rlang::parse_expr(text), error = function(err) NULL)
  if (is.null(e)) {
    .unsafe_spec(where, "it does not parse as a single R expression.")
  }
  if (formula && !(is.call(e) && identical(e[[1]], quote(`~`)))) {
    .unsafe_spec(where, "a formula must be written with `~`.")
  }
  .check_safe_expr(e, where, formula = formula, ...)
  e
}

# Refuse a record holding keys outside `allowed`, or unnamed elements.
.check_spec_keys <- function(rec, allowed, where) {
  if (is.null(rec) || !length(rec)) {
    return(invisible())
  }
  if (!is.list(rec)) {
    .unsafe_spec(where, "it must be a JSON object.")
  }
  nms <- names(rec)
  if (is.null(nms) || !all(nzchar(nms))) {
    .unsafe_spec(where, "every element must be named.")
  }
  bad <- setdiff(nms, allowed)
  if (length(bad)) {
    .unsafe_spec(
      where,
      paste0("unknown key ", paste0("`", bad, "`", collapse = ", "), ".")
    )
  }
  invisible()
}

# Check a function given by name: a single string from the list.
.check_safe_fun_name <- function(v, where) {
  if (!is.character(v) || length(v) != 1L || !v %in% .SAFE_FUN_NAMES) {
    shown <- if (is.character(v) && length(v) == 1L) {
      paste0("`", v, "` is not an allowed function.")
    } else {
      "a function must be named by a single string."
    }
    .unsafe_spec(where, shown)
  }
  invisible()
}

# Check the arguments passed on to a model or summary function: numbers and
# logicals pass, a text value must be one `.SAFE_ARG_OPTIONS` lists for its
# argument, and a nested list is checked the same way.
.check_safe_fun_args <- function(args, where, key = NULL) {
  if (is.null(args) || is.logical(args)) {
    return(invisible())
  }
  if (is.numeric(args)) {
    if (any(abs(args) > .MAX_SIZE_ARG, na.rm = TRUE)) {
      .unsafe_spec(
        where,
        paste0(
          "a number passed on to a function must be at most ",
          format(.MAX_SIZE_ARG, scientific = FALSE),
          "."
        )
      )
    }
    return(invisible())
  }
  if (is.character(args)) {
    ok <- !is.null(key) && all(args %in% .SAFE_ARG_OPTIONS[[key]])
    if (!ok) {
      .unsafe_spec(
        where,
        paste0(
          "text value ",
          paste0("\"", args, "\"", collapse = ", "),
          " is not an allowed option",
          if (!is.null(key)) paste0(" for `", key, "`"),
          "."
        )
      )
    }
    return(invisible())
  }
  if (!is.list(args) || is.object(args)) {
    .unsafe_spec(where, "it must hold numbers, logicals or option strings.")
  }
  nms <- names(args) %||% rep("", length(args))
  for (i in seq_along(args)) {
    named <- !is.na(nms[[i]]) && nzchar(nms[[i]])
    at <- if (named) {
      paste0(where, "$", nms[[i]])
    } else {
      paste0(where, "[[", i, "]]")
    }
    .check_safe_fun_args(args[[i]], at, key = if (named) nms[[i]])
  }
  invisible()
}

# Is `v` of `type`, one of the kinds `.CONST_PARAM_TYPES` names? A missing
# number, flag or string is refused too: the code that reads it expects a
# value.
.is_const_type <- function(v, type) {
  one <- length(v) == 1L && !anyNA(v)
  some <- length(v) >= 1L
  switch(
    type,
    number = is.numeric(v) && one && is.finite(v),
    numbers = is.numeric(v) && some && all(is.finite(v)),
    flag = is.logical(v) && one,
    string = is.character(v) && one,
    "nudge column" = is.character(v) &&
      one &&
      grepl("^\\.vellumplot_nudge_[xy]_[0-9]+$", v),
    "string or NA" = is.atomic(v) &&
      length(v) == 1L &&
      (is.character(v) || is.na(v)),
    "numbers or strings" = (is.numeric(v) || is.character(v)) && some,
    colours = (is.character(v) || (is.logical(v) && all(is.na(v)))) && some,
    "flag, numbers or strings" = (is.logical(v) && one) ||
      ((is.character(v) || is.numeric(v)) && some),
    TRUE
  )
}

# The wording of a type in the refusal.
.CONST_TYPE_WORDS <- c(
  number = "a single finite number",
  numbers = "finite numbers",
  flag = "`true` or `false`",
  string = "a single string",
  "nudge column" = "the name of a hidden nudge column (`.vellumplot_nudge_x_1`)",
  "string or NA" = "a single string or null",
  "numbers or strings" = "numbers or strings",
  colours = "colour strings",
  "flag, numbers or strings" = "`true`, `false`, numbers or strings"
)

# Check a layer's `params` or `stat_params` record against `keys`. `signif`
# says whether the layer is `mark_signif()`, whose `method` names its test
# function; every other `method` picks an option by name. `types` gives the
# type a setting must have, by name (`.CONST_PARAM_TYPES`).
.check_safe_values <- function(
  vals,
  where,
  columns,
  keys,
  signif = FALSE,
  types = NULL
) {
  .check_spec_keys(vals, keys, where)
  for (nm in names(vals)) {
    v <- vals[[nm]]
    at <- paste0(where, "$", nm)
    # an integer arrives tagged (`{".integer": 20}`) and is checked as its value
    if (is.list(v) && identical(names(v), ".integer")) {
      v <- v[[".integer"]]
      if (!is.numeric(v)) {
        .unsafe_spec(at, "an `.integer` record holds numbers.")
      }
    }
    is_formula_rec <- is.list(v) && identical(names(v), ".formula")
    if (is_formula_rec && nm %in% names(types)) {
      # a typed setting holds a value; the reader would build a formula
      .unsafe_spec(
        at,
        paste0(
          "`",
          nm,
          "` must be ",
          .CONST_TYPE_WORDS[[types[[nm]]]],
          ", not a formula."
        )
      )
    } else if (is_formula_rec) {
      .parse_safe_expr(v[[".formula"]], at, columns = columns, formula = TRUE)
    } else if (identical(nm, "formula")) {
      # text, or a `{".formula": ...}` record; a model function would read a
      # formula out of any other object
      .parse_safe_expr(v, at, columns = columns, formula = TRUE)
    } else if (is.list(v) && !is.null(names(v)) && ".formula" %in% names(v)) {
      .unsafe_spec(at, "a formula record holds `.formula` and nothing else.")
    } else if (nm %in% .FUN_NAME_PARAMS || (signif && nm == "method")) {
      .check_safe_fun_name(v, at)
    } else if (nm %in% .FUN_ARG_PARAMS) {
      .check_safe_fun_args(v, at)
    } else if (nm %in% names(.MAX_SIZE_PARAMS)) {
      cap <- .MAX_SIZE_PARAMS[[nm]]
      size <- if (identical(nm, "breaks") && length(v) > 1L) length(v) else v
      if (!is.numeric(size) || any(abs(size) > cap, na.rm = TRUE)) {
        .unsafe_spec(
          at,
          paste0(
            "`",
            nm,
            "` must be a number of at most ",
            format(cap, big.mark = ",", scientific = FALSE),
            "."
          )
        )
      }
    } else if (nm %in% names(types) && !is.null(v)) {
      if (!.is_const_type(v, types[[nm]])) {
        .unsafe_spec(
          at,
          paste0(
            "`",
            nm,
            "` must be ",
            .CONST_TYPE_WORDS[[types[[nm]]]],
            "."
          )
        )
      }
    }
  }
  invisible()
}

# A `field` names a data column, read as a symbol: a single string that is
# not empty, not `...` or `..1`, which R reads as a function's dots, nor
# `.data` or `.env`, the tidy evaluation pronouns, and one of `columns` when
# the data is known (NULL skips that check, as for a stat variable).
.check_field_name <- function(field, where, columns = NULL) {
  if (is.null(field)) {
    return(invisible())
  }
  if (!(is.character(field) && length(field) == 1L && !is.na(field))) {
    .unsafe_spec(where, "it must be a single string.")
  }
  if (!nzchar(field)) {
    .unsafe_spec(where, "it must not be empty.")
  }
  if (grepl("^\\.\\.(\\.|[0-9]+)$", field) || field %in% c(".data", ".env")) {
    .unsafe_spec(where, paste0("`", field, "` cannot name a column."))
  }
  if (!is.null(columns) && !field %in% columns) {
    .unsafe_spec(where, paste0("`", field, "` is not a column of the data."))
  }
  invisible()
}

# Check every piece of a spec IR that becomes code, before `from_spec()`
# builds anything from it. `columns` are the names of the data it is drawn
# from.
.check_spec_safety <- function(spec, columns) {
  layers <- spec[["layers"]]
  if (!is.null(layers) && !is.list(layers)) {
    .unsafe_spec("layers", "it must be a JSON array of layers.")
  }
  param_keys <- unique(c(.MARK_ARGS, .CONST_PARAM_KEYS))
  for (i in seq_along(layers)) {
    L <- layers[[i]]
    at <- paste0("layers[[", i, "]]")
    .check_spec_keys(L, .SPEC_RECORD_KEYS$layer, at)
    # a field is a column of the data the stat (if any) reads; one a stat
    # computes is marked `after_stat`, and checked against the stat's
    # output when the layer is built (`.merge_stat()`)
    field_cols <- columns
    enc <- L[["encoding"]]
    if (
      !is.null(enc) && (!is.list(enc) || (length(enc) && is.null(names(enc))))
    ) {
      .unsafe_spec(paste0(at, "$encoding"), "it must be a JSON object.")
    }
    for (nm in names(enc)) {
      ch <- enc[[nm]]
      where <- paste0(at, "$encoding$", nm)
      .check_spec_keys(ch, .SPEC_RECORD_KEYS$channel, where)
      .check_field_name(
        ch[["field"]],
        paste0(where, "$field"),
        columns = if (!isTRUE(ch[["after_stat"]])) field_cols
      )
      field <- ch[["field"]]
      if (is.null(field) && !is.null(ch[["expr"]])) {
        .parse_safe_expr(
          ch[["expr"]],
          where,
          columns = columns,
          stat = isTRUE(ch[["after_stat"]])
        )
      }
      cond <- ch[["condition"]]
      .check_spec_keys(
        cond,
        .SPEC_RECORD_KEYS$condition,
        paste0(where, "$condition")
      )
      iff <- cond[["if_false"]]
      if (is.character(iff) && length(iff) == 1L) {
        parsed <- tryCatch(rlang::parse_expr(iff), error = function(e) NULL)
        if (rlang::is_call(parsed)) {
          .check_safe_expr(
            parsed,
            paste0(where, "$condition$if_false"),
            columns = columns
          )
        }
      } else if (!is.null(iff) && !(is.atomic(iff) && length(iff) == 1L)) {
        .unsafe_spec(
          paste0(where, "$condition$if_false"),
          "it must be a single value or expression string."
        )
      }
    }
    ia <- L[["interactivity"]]
    for (nm in names(ia)) {
      d <- ia[[nm]]
      # a column, or a tooltip's array of columns; the reader checks the
      # rest of the shape
      many <- is.list(d) && length(d) && is.null(names(d))
      defs <- if (many) d else list(d)
      for (k in seq_along(defs)) {
        if (is.list(defs[[k]]) && !is.null(defs[[k]][["field"]])) {
          .check_field_name(
            defs[[k]][["field"]],
            paste0(
              at,
              "$interactivity$",
              nm,
              if (many) paste0("[[", k, "]]"),
              "$field"
            ),
            field_cols
          )
        }
      }
    }
    .check_safe_values(
      L[["params"]],
      paste0(at, "$params"),
      columns,
      keys = param_keys,
      types = .CONST_PARAM_TYPES
    )
    .check_safe_values(
      L[["stat_params"]],
      paste0(at, "$stat_params"),
      columns,
      keys = .STAT_PARAM_KEYS,
      signif = identical(L[["stat"]], "signif")
    )
  }
  .check_scale_sizes(spec[["scales"]])
  facet <- spec[["facet"]]
  .check_spec_keys(facet, .SPEC_RECORD_KEYS$facet, "facet")
  for (side in c("rows", "cols")) {
    vars <- facet[[side]]
    if (is.list(vars)) {
      if (
        !all(vapply(vars, function(v) is.character(v) && length(v) == 1L, NA))
      ) {
        .unsafe_spec(paste0("facet$", side), "it must list variable names.")
      }
      vars <- unlist(vars, use.names = FALSE)
    }
    if (!is.null(vars) && !is.character(vars)) {
      .unsafe_spec(paste0("facet$", side), "it must list variable names.")
    }
    for (j in seq_along(vars)) {
      # a name that does not parse, or that names a column as it is, is
      # read as that column, which must be one of the data's
      # (`.facet_entry_expr()`)
      .check_safe_expr(
        .facet_entry_expr(vars[[j]], columns),
        paste0("facet$", side, "[[", j, "]]"),
        columns = columns
      )
    }
  }
  invisible()
}

# Refuse a scale or secondary axis that lists more than `.MAX_SCALE_VALUES`
# breaks or labels. A date or date-time record counts the values under its
# tag; the reader checks the rest of each slot's shape.
.check_scale_sizes <- function(scales) {
  if (!is.list(scales)) {
    return(invisible())
  }
  count <- function(v) {
    if (.is_time_ir(v)) {
      v <- v[[intersect(names(v), .TIME_TAGS)[[1]]]]
    }
    length(v)
  }
  check <- function(rec, where) {
    for (slot in c("breaks", "labels")) {
      if (count(rec[[slot]]) > .MAX_SCALE_VALUES) {
        .unsafe_spec(
          paste0(where, "$", slot),
          paste0(
            "a scale may list at most ",
            format(.MAX_SCALE_VALUES, big.mark = ",", scientific = FALSE),
            " ",
            slot,
            "."
          )
        )
      }
    }
  }
  for (i in seq_along(scales)) {
    rec <- scales[[i]]
    if (!is.list(rec)) {
      next
    }
    at <- paste0("scales[[", i, "]]")
    check(rec, at)
    if (is.list(rec[["sec_axis"]])) {
      check(rec[["sec_axis"]], paste0(at, "$sec_axis"))
    }
  }
  invisible()
}

# A checked formula text -> the formula, rebuilt in the formula sandbox. A
# namespaced basis function (`splines::ns`) is read as its bare name, which
# the sandbox binds to that function.
.safe_formula <- function(text) {
  strip <- function(e) {
    if (!is.call(e)) {
      return(e)
    }
    fn <- e[[1]]
    if (is.call(fn) && identical(fn[[1]], quote(`::`))) {
      e[[1]] <- fn[[3]]
    }
    e[-1] <- lapply(as.list(e)[-1], strip)
    e
  }
  e <- strip(rlang::parse_expr(text))
  # `~` builds the formula without evaluating its sides
  f <- eval(e, baseenv())
  environment(f) <- .spec_formula_env()
  f
}

# Look up an allowed function by name in base or stats, never through the
# search path.
.base_fun <- function(nm) {
  get0(nm, envir = baseenv(), inherits = FALSE) %||%
    get0(nm, envir = asNamespace("stats"), inherits = FALSE)
}

# The environment untrusted expressions are evaluated in: the allowed
# functions and constants, and nothing else, not even the base environment.
.spec_sandbox <- function() {
  if (is.null(.spec_sandbox_env$env)) {
    env <- new.env(parent = emptyenv())
    for (nm in c(.SAFE_CALLS, .SAFE_SYMBOLS)) {
      val <- if (identical(nm, "after_stat")) after_stat else .base_fun(nm)
      if (!is.null(val)) {
        assign(nm, val, envir = env)
      }
    }
    lockEnvironment(env, bindings = TRUE)
    .spec_sandbox_env$env <- env
  }
  .spec_sandbox_env$env
}

# The environment an untrusted formula is evaluated in, a child of the
# sandbox that adds the basis functions. `model.frame()` gathers a
# formula's variables by evaluating `list(...)` in it, so `list()` sits in a
# parent between the two: channel expressions, evaluated in the sandbox,
# cannot reach it, and the check refuses it in a formula.
.spec_formula_env <- function() {
  if (is.null(.spec_sandbox_env$formula)) {
    private <- new.env(parent = .spec_sandbox())
    assign("list", base::list, envir = private)
    lockEnvironment(private, bindings = TRUE)
    env <- new.env(parent = private)
    assign("poly", stats::poly, envir = env)
    if (requireNamespace("splines", quietly = TRUE)) {
      assign("ns", getExportedValue("splines", "ns"), envir = env)
      assign("bs", getExportedValue("splines", "bs"), envir = env)
    }
    lockEnvironment(env, bindings = TRUE)
    .spec_sandbox_env$formula <- env
  }
  .spec_sandbox_env$formula
}

# The environment `mgcv::gam()` evaluates an untrusted formula in: the
# formula sandbox plus mgcv's smooth constructors `s()`, `te()` and `ti()`.
.spec_gam_env <- function() {
  env <- new.env(parent = .spec_formula_env())
  for (nm in c("s", "te", "ti")) {
    assign(nm, getExportedValue("mgcv", nm), envir = env)
  }
  env
}

.spec_sandbox_env <- new.env(parent = emptyenv())
