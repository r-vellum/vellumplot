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
.SAFE_FORMULA_CALLS <- c("~", ":", "poly", "s", "te", "ti", "ns", "bs")

# Namespaced basis functions a formula may name in full.
.SAFE_NS_CALLS <- c("splines::ns", "splines::bs", "mgcv::s", "mgcv::te")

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
# (`fun`, `fun.min`, `fun.max`), distributions (`distribution`), tests
# (`mark_signif(method = )`), the curve of `mark_function()`, and the model
# families and missing-value handlers passed in `method.args`.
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
  "kruskal.test",
  "gaussian",
  "binomial",
  "poisson",
  "Gamma",
  "inverse.gaussian",
  "quasi",
  "quasibinomial",
  "quasipoisson",
  "na.omit",
  "na.exclude",
  "na.fail",
  "na.pass"
)

# Parameters whose text value is looked up as a function.
.FUN_NAME_PARAMS <- c("fun", "fun.min", "fun.max", "fun.data", "distribution")

# Parameters holding extra arguments that are passed on to a function, where
# a text value can name another function (`glm(family = )`, `na.action`).
.FUN_ARG_PARAMS <- c("method.args", "fun.args", "args")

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
    for (arg in as.list(e)[-1]) {
      walk(arg, stat)
    }
    invisible()
  }
  walk(e, stat)
}

# Parse `text` from field `where` and check it; a parse failure is reported
# as the refusal too, so no partial evaluation happens.
.parse_safe_expr <- function(text, where, ...) {
  e <- tryCatch(rlang::parse_expr(text), error = function(err) NULL)
  if (is.null(e)) {
    .unsafe_spec(where, "it does not parse as a single R expression.")
  }
  .check_safe_expr(e, where, ...)
  e
}

# Check a function given by name.
.check_safe_fun_name <- function(v, where) {
  if (is.character(v) && length(v) == 1L && !v %in% .SAFE_FUN_NAMES) {
    .unsafe_spec(where, paste0("`", v, "` is not an allowed function."))
  }
  invisible()
}

# Check text values in a list of arguments passed on to a function: a value
# that names a function must be on the list (option strings like
# `method = "REML"` name none and pass).
.check_safe_fun_args <- function(args, where) {
  if (is.character(args)) {
    for (v in args) {
      if (
        !is.na(v) &&
          exists(v, envir = globalenv(), mode = "function") &&
          !v %in% .SAFE_FUN_NAMES
      ) {
        .unsafe_spec(where, paste0("`", v, "` is not an allowed function."))
      }
    }
  } else if (is.list(args)) {
    nms <- names(args) %||% rep("", length(args))
    for (i in seq_along(args)) {
      key <- if (nzchar(nms[[i]])) {
        paste0("$", nms[[i]])
      } else {
        paste0("[[", i, "]]")
      }
      .check_safe_fun_args(args[[i]], paste0(where, key))
    }
  }
  invisible()
}

# Check a layer's `params` or `stat_params` record. `signif` says whether the
# layer is `mark_signif()`, whose `method` names its test function; every
# other `method` picks an option by name.
.check_safe_values <- function(vals, where, columns, signif = FALSE) {
  for (nm in names(vals)) {
    v <- vals[[nm]]
    at <- paste0(where, "$", nm)
    if (is.list(v) && !is.null(v[[".formula"]])) {
      .parse_safe_expr(v[[".formula"]], at, columns = columns, formula = TRUE)
    } else if (identical(nm, "formula") && is.character(v)) {
      .parse_safe_expr(v, at, columns = columns, formula = TRUE)
    } else if (nm %in% .FUN_NAME_PARAMS || (signif && nm == "method")) {
      .check_safe_fun_name(v, at)
    } else if (nm %in% .FUN_ARG_PARAMS) {
      .check_safe_fun_args(v, at)
    }
  }
  invisible()
}

# Check every piece of a spec IR that becomes code, before `from_spec()`
# builds anything from it. `columns` are the names of the data it is drawn
# from.
.check_spec_safety <- function(spec, columns) {
  for (i in seq_along(spec$layers)) {
    L <- spec$layers[[i]]
    at <- paste0("layers[[", i, "]]")
    for (nm in names(L$encoding)) {
      ch <- L$encoding[[nm]]
      where <- paste0(at, "$encoding$", nm)
      if (is.null(ch$field) && !is.null(ch$expr)) {
        .parse_safe_expr(
          ch$expr,
          where,
          columns = columns,
          stat = isTRUE(ch$after_stat)
        )
      }
      iff <- ch$condition$if_false
      if (is.character(iff) && length(iff) == 1L) {
        parsed <- tryCatch(rlang::parse_expr(iff), error = function(e) NULL)
        if (rlang::is_call(parsed)) {
          .check_safe_expr(
            parsed,
            paste0(where, "$condition$if_false"),
            columns = columns
          )
        }
      }
    }
    .check_safe_values(L$params, paste0(at, "$params"), columns)
    .check_safe_values(
      L$stat_params,
      paste0(at, "$stat_params"),
      columns,
      signif = identical(L$stat, "signif")
    )
  }
  for (side in c("rows", "cols")) {
    vars <- unlist(spec$facet[[side]], use.names = FALSE)
    for (j in seq_along(vars)) {
      e <- tryCatch(rlang::parse_expr(vars[[j]]), error = function(err) NULL)
      # a name that does not parse is read as a column name, not as code
      if (!is.null(e)) {
        .check_safe_expr(
          e,
          paste0("facet$", side, "[[", j, "]]"),
          columns = columns
        )
      }
    }
  }
  invisible()
}

# The environment untrusted expressions are evaluated in: the allowed
# functions and constants, and nothing else, not even the base environment.
# `list()` and `::` are there for `model.frame()`, which gathers a formula's
# variables by evaluating `list(...)` in the formula's environment, terms
# such as `splines::ns(x, 3)` among them; the check never lets a spec call
# `list()`, and allows `::` only for the basis functions in `.SAFE_NS_CALLS`.
.spec_sandbox <- function() {
  if (is.null(.spec_sandbox_env$env)) {
    env <- new.env(parent = emptyenv())
    fns <- c(.SAFE_CALLS, .SAFE_FORMULA_CALLS, .SAFE_SYMBOLS, "list", "::")
    for (nm in fns) {
      val <- switch(
        nm,
        after_stat = after_stat,
        s = ,
        te = ,
        ti = NULL,
        ns = ,
        bs = if (requireNamespace("splines", quietly = TRUE)) {
          getExportedValue("splines", nm)
        },
        get0(nm, envir = baseenv(), inherits = FALSE) %||%
          get0(nm, envir = asNamespace("stats"), inherits = FALSE)
      )
      if (!is.null(val)) {
        assign(nm, val, envir = env)
      }
    }
    lockEnvironment(env, bindings = TRUE)
    .spec_sandbox_env$env <- env
  }
  .spec_sandbox_env$env
}

.spec_sandbox_env <- new.env(parent = emptyenv())
