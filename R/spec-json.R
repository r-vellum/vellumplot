#' @include spec-serialize.R
NULL

# ---------------------------------------------------------------------------
# JSON marshalling of the spec IR.
#
# `spec_to_json()` / `spec_from_json()` are thin adapters over `as_spec()` /
# `from_spec()` and `jsonlite`. The JSON *is* the public contract consumed by the
# MCP tools and any external agent; `spec_schema()` returns the bundled JSON
# Schema so a caller can validate a spec before `from_spec()`.
# ---------------------------------------------------------------------------

# Read a JSON spec -- a JSON string, a character vector of lines, or a path to a
# file -- into a plain IR list. A single string with no `{`/newline that names an
# existing file is read from disk. `simplifyDataFrame`/`Matrix` are OFF so nested
# records stay lists (the shape the `*_from_ir` readers expect). Single source
# for `spec_from_json()`, `spec_diagnose()`, and `spec_from_vegalite()`.
.read_json_spec <- function(x, what) {
  .need_pkg("jsonlite", what)
  if (length(x) == 1 && !grepl("[{\n]", x) && file.exists(x)) {
    x <- readLines(x, warn = FALSE)
  }
  jsonlite::fromJSON(
    paste(x, collapse = "\n"),
    simplifyVector = TRUE,
    simplifyDataFrame = FALSE,
    simplifyMatrix = FALSE
  )
}

#' Serialize a plot to / from a JSON spec string
#'
#' `spec_to_json()` renders a [PlotSpec] as a JSON string (via [as_spec()]);
#' `spec_from_json()` parses one back into a `PlotSpec` (via [from_spec()]). This
#' is the portable wire format for the LLM / agent tooling and the Vega-Lite
#' bridge. See [as_spec()] for the serializable subset and its guarantees.
#'
#' Numbers are written in the fewest digits that read back to the same
#' double, so inline data, limits and breaks survive a round trip bit for bit.
#' JSON has no infinity or NaN, so `Inf`, `-Inf` and `NaN` are written as the
#' strings `"Inf"`, `"-Inf"` and `"NaN"` and read back as numbers; `NA` is
#' written as `null`.
#'
#' @param plot A [PlotSpec].
#' @param json A JSON spec string (or a path to a `.json` file).
#' @param pretty Whether to pretty-print (default `TRUE`).
#' @param data,env Passed to [from_spec()] — a data frame for a by-reference
#'   spec, and the environment channel expressions are re-quoted in (used only
#'   when `trusted = TRUE`).
#' @param trusted Passed to [from_spec()]. By default (`FALSE`) the spec is
#'   untrusted input: every expression, formula and function name in it is
#'   checked against an allowlist before anything is evaluated (see the
#'   Security section). `TRUE` runs them as ordinary R code; use it only for
#'   a spec you wrote yourself.
#' @section Security:
#' A JSON spec can hold R code as text (a channel `"expr"`, a facet variable,
#' a formula, a function name such as `"fun": "mean"`), and JSON often comes
#' from outside the session: an LLM agent, a file, a web request. So
#' `spec_from_json()` reads it as untrusted. Each expression may only use data
#' columns, constants, operators and a fixed set of pure functions (`log()`,
#' `factor()`, `paste()`, [after_stat()], ...; the full list is under
#' Security in [from_spec()]), and is evaluated in a sandbox that holds just
#' those. Anything else, such as `{`, `<-`, `system()`, `get()` or `::`, is
#' refused with a `vellumplot_unsafe_spec` error that names the field and the
#' function, before any of the spec runs. Function names and options given
#' as text in a layer's parameters must come from fixed lists too, and a key
#' a spec record does not have is refused. If you wrote the spec yourself and
#' it calls other functions, read it with `trusted = TRUE`.
#'
#' @return `spec_to_json()` returns a length-1 JSON string; `spec_from_json()`
#'   returns a [PlotSpec].
#' @seealso [as_spec()], [spec_schema()], [vplot_from_spec()]
#' @examplesIf requireNamespace("jsonlite", quietly = TRUE)
#' p <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
#' json <- spec_to_json(p)
#' p2 <- spec_from_json(json)
#' @export
spec_to_json <- function(plot, pretty = TRUE) {
  .spec_enter()
  .need_pkg("jsonlite", "spec_to_json()")
  jsonlite::toJSON(
    .json_exact_doubles(as_spec(.free_plot(plot))),
    auto_unbox = TRUE,
    null = "null",
    na = "null",
    pretty = pretty,
    digits = NA,
    json_verbatim = TRUE
  )
}

# `digits = NA` writes 15 significant digits, which reads most doubles back
# exactly but not all (`rnorm()` data, a computed limit): their last bit
# changes and with it ticks and statistics. A double vector holding such a
# value is written ahead of time as verbatim JSON, each number in the fewest
# digits (15 to 17) that read back to the same double; every other vector is
# left to jsonlite and keeps its usual short form.
.json_exact_doubles <- function(x, nonfinite = c("string", "null")) {
  nonfinite <- match.arg(nonfinite)
  if (is.list(x)) {
    if (length(x)) {
      x[] <- lapply(x, .json_exact_doubles, nonfinite = nonfinite)
    }
    return(x)
  }
  asis <- inherits(x, "AsIs")
  plain <- is.null(oldClass(x)) || identical(oldClass(x), "AsIs")
  if (!is.double(x) || !plain || !is.null(dim(x))) {
    return(x)
  }
  fin <- is.finite(x)
  v <- x[fin]
  num <- sprintf("%.15g", v)
  off <- as.numeric(num) != v
  # JSON has no infinity or NaN: they are written as the strings "Inf",
  # "-Inf" and "NaN" inside an array, which jsonlite reads back as numbers
  # (a bare string would stay text, as a text label "Inf" must); NA is null.
  # `nonfinite = "null"` writes them as null too, for readers that take no
  # such strings.
  special <- !fin & !(is.na(x) & !is.nan(x))
  if (identical(nonfinite, "null")) {
    special[] <- FALSE
  }
  if (!any(off) && !any(special)) {
    return(x)
  }
  num[off] <- sprintf("%.16g", v[off])
  off <- as.numeric(num) != v
  num[off] <- sprintf("%.17g", v[off])
  out <- rep("null", length(x))
  out[fin] <- num
  out[special] <- paste0('"', as.character(x[special]), '"')
  txt <- if (length(x) == 1L && !asis && !any(special)) {
    out
  } else {
    paste0("[", paste(out, collapse = ","), "]")
  }
  structure(txt, class = "json")
}

#' @rdname spec_to_json
#' @export
spec_from_json <- function(
  json,
  data = NULL,
  env = globalenv(),
  trusted = FALSE
) {
  spec <- .read_json_spec(json, "spec_from_json()")
  from_spec(spec, data = data, env = env, trusted = trusted)
}

#' The vellumplot spec JSON Schema
#'
#' Returns the bundled JSON Schema (Draft 2020-12) describing a serializable
#' vellumplot spec — the input contract for [spec_from_json()] and the MCP
#' `render_spec` / `get_schema` tools. An agent can validate a generated spec
#' against it before rendering.
#'
#' @param as A character scalar: `"string"` (raw JSON, the default), `"list"`
#'   (parsed R list), or `"path"` (the file path in the installed package).
#' @return The schema as a string, a list, or a file path.
#' @seealso [spec_to_json()], [spec_fields()]
#' @examplesIf requireNamespace("jsonlite", quietly = TRUE)
#' schema <- spec_schema(as = "list")
#' schema$title
#' @export
spec_schema <- function(as = c("string", "list", "path")) {
  as <- rlang::arg_match(as)
  path <- system.file(
    "schema",
    "vellumplot-spec-v1.json",
    package = "vellumplot"
  )
  if (!nzchar(path)) {
    cli::cli_abort(
      "The bundled spec schema was not found in the installed package."
    )
  }
  if (identical(as, "path")) {
    return(path)
  }
  txt <- paste(readLines(path, warn = FALSE), collapse = "\n")
  if (identical(as, "string")) {
    return(txt)
  }
  .need_pkg("jsonlite", "spec_schema(as = \"list\")")
  jsonlite::fromJSON(txt, simplifyVector = TRUE, simplifyDataFrame = FALSE)
}
