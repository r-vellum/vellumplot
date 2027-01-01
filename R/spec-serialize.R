#' @include classes.R spec-safety.R
NULL

# ---------------------------------------------------------------------------
# The spec serializer.
#
# `as_spec()` walks a PlotSpec into a plain, nested, serializable R list (the
# intermediate representation, "IR"); `from_spec()` rebuilds a PlotSpec from it.
# The IR is what `spec_to_json()` / `spec_from_json()` (spec-json.R) marshal, and
# what the Vega-Lite bridge (spec-vegalite.R) and the MCP tools consume.
#
# DESIGN
#   * The IR is a *serializable subset* of the full spec. Encoding-level state
#     (layers, encodings, params, stats, scales, coord, facet, labels, page size)
#     round-trips exactly. Styling and opaque state that a JSON document cannot
#     faithfully carry (custom transform functions, gradient paints, hand-built
#     patterns, sketch geometry, secondary-axis functions, sf CRS objects) is
#     REFUSED with a classed `vellumplot_unserializable` error naming the exact
#     slot -- never silently dropped. A constructor-built pattern fill is
#     written as its recipe (`.pattern_to_ir()`). The one documented exception
#     is theme element customisation, which is styling orthogonal to the data
#     spec: it is dropped with a warning and the preset is kept (see
#     `.theme_to_ir`).
#   * Channels hold rlang quosures. The IR stores the *expression text* (via
#     `as_label()`), not the quosure -- the captured environment is dropped. This
#     is faithful for the common cases (a bare column symbol, or a simple
#     transform like `log(x)` / `factor(cyl)`); it is a documented limitation for
#     expressions that close over local variables.
#   * `from_spec()` rebuilds S7 objects *directly* (not via the enquos-based user
#     constructors), so it does not depend on those constructors' internals.
# ---------------------------------------------------------------------------

# The IR schema version. Bump on any breaking change to the IR shape; the JSON
# bridge writes it as the top-level `version`, and `from_spec()` checks it.
.SPEC_VERSION <- "1"

# Raise the classed refusal used throughout the serializer. `slot` names the
# offending piece so an agent / caller can act on it. Inside `as_spec()` the
# refusal names the exported function the user called (`as_spec()`, or
# `spec_to_json()` and `spec_to_vegalite()`, which record themselves first:
# `.spec_enter()`), however deep in the writer it is raised: the helpers
# that find it are no function the user called.
.unserializable <- function(slot, detail, call = rlang::caller_env()) {
  call <- .spec_state$call %||% call
  cli::cli_abort(
    c(
      "Cannot serialize {.field {slot}}.",
      "x" = "{detail}",
      "i" = "The spec serializer supports a documented subset; see {.help vellumplot::as_spec}."
    ),
    class = "vellumplot_unserializable",
    call = call
  )
}

# TRUE for a plain, JSON-expressible atomic value (or NULL / a plain list of
# such). Functions, closures, environments, and tagged S3/S4 objects are not.
.is_plain <- function(x) {
  if (is.null(x)) {
    return(TRUE)
  }
  if (is.function(x) || is.environment(x)) {
    return(FALSE)
  }
  if (is.list(x)) {
    # a bare list is fine; a data.frame / transform object / S3 record is not.
    if (!is.null(attr(x, "class")) && !identical(class(x), "list")) {
      return(FALSE)
    }
    return(all(vapply(x, .is_plain, logical(1))))
  }
  # a plain atomic vector carries no S3 class (a factor / Date / units does).
  is.atomic(x) && is.null(attr(x, "class"))
}

# --- channels ---------------------------------------------------------------

# One `channel` -> a plain IR record. A bare symbol becomes `field`; any other
# expression becomes `expr` (its deparsed text). `after_stat` and a conditional
# encoding are captured structurally.
.channel_to_ir <- function(ch, aes) {
  expr <- rlang::quo_get_expr(ch@expr)
  label <- rlang::as_label(expr)
  out <- list()
  if (rlang::is_symbol(expr)) {
    out$field <- rlang::as_string(expr)
  } else {
    out$expr <- label
  }
  if (nzchar(ch@type)) {
    out$type <- ch@type
  }
  if (isTRUE(ch@after)) {
    out$after_stat <- TRUE
  }
  if (!is.null(ch@condition)) {
    cond <- ch@condition
    ir <- list(selection = cond$selection, empty = cond$empty %||% TRUE)
    if (!is.null(cond$if_false)) {
      # if_false is a quosure or a constant; capture its text/value.
      iff <- cond$if_false
      ir$if_false <- if (rlang::is_quosure(iff)) {
        rlang::as_label(rlang::quo_get_expr(iff))
      } else {
        iff
      }
    }
    out$condition <- ir
  }
  out
}

# The inverse: an IR channel record -> a `channel` S7 object. The expression is
# re-parsed into a quosure evaluated in `env` (the global env by default), so a
# bare field resolves against the data at compile time.
.channel_from_ir <- function(rec, env) {
  # A `field` is a plain column reference: use it as a symbol so a non-syntactic
  # name ("Sepal Width", routine from Vega-Lite import) resolves as a column
  # rather than failing to `parse_expr()` as code. Only `expr` is parsed.
  if (!is.null(rec[["field"]])) {
    expr <- rlang::sym(rec[["field"]])
  } else if (!is.null(rec[["expr"]])) {
    expr <- rlang::parse_expr(rec[["expr"]])
  } else {
    cli::cli_abort("A channel needs a {.field field} or {.field expr}.")
  }
  q <- rlang::new_quosure(expr, env = env)
  condition <- NULL
  if (!is.null(rec[["condition"]])) {
    c_ir <- rec[["condition"]]
    if_false <- c_ir[["if_false"]]
    if (is.character(if_false) && length(if_false) == 1) {
      # A bare colour/number string stays a constant; only a genuine *call*
      # (e.g. `rgb(...)`, `x > 3`) is re-quoted. A bare symbol like "red" is a
      # colour name, not a variable reference -- `is_syntactic_literal()` would
      # (wrongly) treat it as an expression and re-quote it into a quosure that
      # evaluates the missing variable `red`.
      parsed <- tryCatch(rlang::parse_expr(if_false), error = function(e) NULL)
      if (!is.null(parsed) && rlang::is_call(parsed)) {
        if_false <- rlang::new_quosure(parsed, env = env)
      }
    }
    condition <- list(
      selection = c_ir[["selection"]],
      if_false = if_false,
      empty = c_ir[["empty"]] %||% TRUE
    )
  }
  channel(
    expr = q,
    type = rec[["type"]] %||% "",
    after = isTRUE(rec[["after_stat"]]),
    condition = condition
  )
}

# --- effects ----------------------------------------------------------------

.EFFECT_IR <- list(
  GlowSpec = list(
    name = "glow",
    slots = c("size", "layers", "alpha", "blend", "color")
  ),
  OutlineSpec = list(name = "outline", slots = c("size", "color", "alpha")),
  ShadowSpec = list(
    name = "shadow",
    slots = c("x", "y", "color", "alpha", "spread", "layers")
  ),
  MotionSpec = list(
    name = "motion",
    slots = c("x", "y", "n", "alpha", "decay", "spread", "blend", "color")
  )
)

.effect_to_ir <- function(eff) {
  cls <- class(eff)[1]
  # S7 class names are namespaced ("vellumplot::GlowSpec"); take the leaf.
  leaf <- sub("^.*::", "", cls)
  spec <- .EFFECT_IR[[leaf]]
  if (is.null(spec)) {
    .unserializable("effect", paste0("unknown effect class ", cls, "."))
  }
  out <- list(effect = spec$name)
  for (s in spec$slots) {
    out[[s]] <- S7::prop(eff, s)
  }
  out
}

.effect_from_ir <- function(rec) {
  ctor <- switch(
    rec$effect,
    glow = GlowSpec,
    outline = OutlineSpec,
    shadow = ShadowSpec,
    motion = ,
    echo = MotionSpec,
    .unserializable("effect", paste0("unknown effect ", rec$effect, "."))
  )
  args <- rec[setdiff(names(rec), "effect")]
  # JSON has no integer/double distinction: restore the integer slots, and widen
  # a whole number that `jsonlite` read back as an integer (`outline()`'s
  # `size = 1`, `motion()`'s `y = 0`) to the <double> every other numeric slot
  # expects.
  for (slot in names(args)) {
    if (slot %in% c("layers", "n")) {
      args[[slot]] <- as.integer(args[[slot]])
    } else if (is.integer(args[[slot]])) {
      args[[slot]] <- as.double(args[[slot]])
    }
  }
  do.call(ctor, args)
}

# --- pattern fills ----------------------------------------------------------

# The pattern constructors a spec can name, by the recipe `type` they record
# (`.with_recipe()` in pattern.R).
.PATTERN_CTORS <- list(
  stripe = function(...) pattern_stripe(...),
  crosshatch = function(...) pattern_crosshatch(...),
  grid = function(...) pattern_grid(...),
  dot = function(...) pattern_dot(...),
  checker = function(...) pattern_checker(...),
  hatch = function(...) pattern_hatch(...)
)

.is_pattern <- function(x) inherits(x, c("vellum_pattern", "vellum_hatch"))

# A pattern fill -> its IR record `{".pattern": {"type": ..., <arguments>}}`:
# the constructor and arguments that built it, a transparent `bg`
# (NA) left out. Only a pattern a vellumplot constructor built, and that
# rebuilds identically from its recipe, is written; one built with
# `vellum::vl_pattern()` or edited afterwards is refused, never approximated.
.pattern_to_ir <- function(pat, slot) {
  rec <- attr(pat, "vellumplot_pattern", exact = TRUE)
  if (!is.null(rec) && !is.null(.PATTERN_CTORS[[rec$type %||% ""]])) {
    # rebuilt from the recipe as recorded (an integer `size = 2L` stays one)
    if (identical(.pattern_from_ir(rec, widen = FALSE), pat)) {
      if (length(rec$bg) == 1L && is.na(rec$bg)) {
        rec$bg <- NULL
      }
      # written as the doubles a JSON round trip gives back, so the spec (and
      # its hash) is the same before and after one
      rec <- lapply(rec, function(v) if (is.integer(v)) as.double(v) else v)
      return(list(`.pattern` = rec))
    }
  }
  .unserializable(
    slot,
    paste(
      "only a pattern built by a vellumplot constructor (pattern_stripe(),",
      "pattern_crosshatch(), pattern_grid(), pattern_dot(), pattern_checker(),",
      "pattern_hatch()) and left unchanged is serializable."
    )
  )
}

# The inverse: a recipe (the `.pattern` record) -> the pattern, rebuilt by its
# constructor. JSON has no integer type, so a whole number read back as an
# integer is widened to the double the constructors take (`widen`).
.pattern_from_ir <- function(rec, widen = TRUE) {
  ctor <- .PATTERN_CTORS[[rec$type %||% ""]]
  if (is.null(ctor)) {
    cli::cli_abort(
      "Unknown pattern type {.val {rec$type}} in the spec.",
      call = NULL
    )
  }
  args <- rec[setdiff(names(rec), "type")]
  for (nm in names(args)) {
    if (widen && is.integer(args[[nm]])) {
      args[[nm]] <- as.double(args[[nm]])
    }
  }
  do.call(ctor, args)
}

# Is `v` a pattern's IR record?
.is_pattern_ir <- function(v) is.list(v) && !is.null(v[[".pattern"]])

# --- params / stat_params ---------------------------------------------------

# Constant aesthetics and stat params are eagerly-evaluated values. Plain values
# pass through; a formula is captured as text (round-trips via as.formula); a
# pattern fill as its constructor recipe (`.pattern_to_ir()`); a stat's
# function parameter (`fun = median`) as the name of the base R or stats
# function it is (`.fun_param_name()`); any other opaque object
# (paint/function) is refused.
.values_to_ir <- function(vals, slot) {
  out <- list()
  for (nm in names(vals)) {
    v <- vals[[nm]]
    if (
      is.function(v) &&
        identical(slot, "stat_params") &&
        nm %in% .FUN_NAME_PARAMS
    ) {
      out[[nm]] <- .fun_param_name(v, nm, slot)
    } else if (inherits(v, "formula")) {
      out[[nm]] <- list(`.formula` = paste(deparse(v), collapse = " "))
    } else if (.is_pattern(v)) {
      out[[nm]] <- .pattern_to_ir(v, paste0(slot, "$", nm))
    } else if (is.integer(v)) {
      # JSON has no integer type, so `jsonlite` widens an integer to double on
      # read (changing `typeof`, the spec hash, and any `is.integer()`-sensitive
      # stat). Tag it so `.values_from_ir()` can restore the integer.
      out[[nm]] <- list(`.integer` = v)
    } else if (.is_plain(v)) {
      out[[nm]] <- v
    } else {
      .unserializable(
        paste0(slot, "$", nm),
        paste0(
          "a ",
          class(v)[1],
          " value is not serializable (paint/function/opaque object)."
        )
      )
    }
  }
  out
}

# The name a stat's function parameter `nm` (`fun`, `fun.min`, `distribution`,
# ...) is written as: a spec holds a function by its name, which the stat
# looks up again when it computes (`.stat_fun()`, in base R and stats
# first), so only a function of base R or stats found there by that same
# name is written. Any other function (a closure, another package's, one of
# the user's that masks a base R or stats name) is refused, naming the
# argument.
.fun_param_name <- function(f, nm, slot) {
  found <- function(cand) {
    for (n in cand) {
      g <- .base_stats_fun(n)
      if (!is.null(g) && identical(g, f)) {
        return(n)
      }
    }
    NULL
  }
  # the usual summaries first, so a function known by several names is
  # written by the one people use
  hit <- found(.SERIAL_FUN_NAMES) %||%
    found(sort(c(ls(baseenv()), getNamespaceExports("stats"))))
  if (is.null(hit)) {
    .unserializable(
      paste0(slot, "$", nm),
      paste0(
        "`",
        nm,
        "` is a function that is not one of base R or stats; a spec ",
        "holds a function by its name. Give it as a name (",
        nm,
        " = \"median\") or as a base R or stats function."
      )
    )
  }
  hit
}

# Functions a stat parameter commonly names, tried before the rest of base R
# and stats.
.SERIAL_FUN_NAMES <- c(
  "mean",
  "median",
  "min",
  "max",
  "sum",
  "length",
  "sd",
  "var",
  "IQR",
  "mad",
  "qnorm",
  "qexp",
  "qunif",
  "qt"
)

# A trusted spec rebuilds a formula in the global environment. An untrusted
# one (already checked by `.check_spec_safety()`) rebuilds it in the formula
# sandbox, a `formula` given as text included, so that a model function
# never turns text into a formula in a frame of its own.
.values_from_ir <- function(ir, trusted = TRUE) {
  out <- list()
  for (nm in names(ir)) {
    v <- ir[[nm]]
    if (is.list(v) && !is.null(v[[".formula"]])) {
      out[[nm]] <- if (trusted) {
        stats::as.formula(v[[".formula"]], env = globalenv())
      } else {
        .safe_formula(v[[".formula"]])
      }
    } else if (!trusted && identical(nm, "formula") && is.character(v)) {
      out[[nm]] <- .safe_formula(v)
    } else if (.is_pattern_ir(v)) {
      out[[nm]] <- .pattern_from_ir(v[[".pattern"]])
    } else if (is.list(v) && !is.null(v[[".integer"]])) {
      out[[nm]] <- as.integer(v[[".integer"]])
    } else if (is.integer(v)) {
      # A genuine integer arrives tagged (above), so an untagged one is a whole
      # double (`bins = 10`, `size = 3`) that `jsonlite` read back as integer.
      out[[nm]] <- as.double(v)
    } else if (is.null(v)) {
      # a constant NA (`shape = NA`) is written as JSON null; `[[<-` would
      # drop the setting
      out[nm] <- list(NA)
    } else {
      out[[nm]] <- v
    }
  }
  out
}

# --- layers -----------------------------------------------------------------

.layer_to_ir <- function(L) {
  if (!is.null(L@sketch)) {
    .unserializable(
      "layer$sketch",
      "a hand-drawn sketch is styling and cannot be serialized."
    )
  }
  if (!is.null(L@clip)) {
    .unserializable(
      "layer$clip",
      "a per-layer clip geometry is not serializable."
    )
  }
  enc <- list()
  for (nm in names(L@encoding)) {
    enc[[nm]] <- .channel_to_ir(L@encoding[[nm]], nm)
  }
  out <- list(mark = L@mark)
  # the constructor, when the mark and stat do not already point to it, so a
  # spec written before layers recorded it reads back the same
  ctor <- .layer_constructor(L)
  if (!identical(ctor, .derived_constructor(L))) {
    out[["function"]] <- ctor
  }
  if (length(enc)) {
    out$encoding <- enc
  }
  params <- .values_to_ir(L@params, "params")
  if (length(params)) {
    out$params <- params
  }
  if (!identical(L@stat, "identity")) {
    out$stat <- L@stat
  }
  sp <- .values_to_ir(L@stat_params, "stat_params")
  if (length(sp)) {
    out$stat_params <- sp
  }
  if (!identical(L@position, "identity")) {
    out$position <- L@position
  }
  if (!identical(L@blend, "normal")) {
    out$blend <- L@blend
  }
  if (!identical(L@z, 0L)) {
    out$z <- L@z
  }
  if (length(L@effects)) {
    out$effects <- lapply(L@effects, .effect_to_ir)
  }
  ia <- .interactivity_to_ir(L@interactivity)
  if (length(ia)) {
    out$interactivity <- ia
  }
  # an annotation (annotate(), expand_limits()) names no axis or legend and
  # takes no plot-level keys, so the flag travels with the layer
  if (isTRUE(L@annotation)) {
    out$annotation <- TRUE
  }
  out
}

# A layer's own data, written inline as the plot's data is. `from_spec(data =)`
# supplies only the plot's data, so a frame too large (or of a kind) to inline
# could not be given back, and is refused.
.layer_data_to_ir <- function(df, i) {
  where <- paste0("layers[[", i, "]]$data")
  if (!is.data.frame(df)) {
    .unserializable(where, "a layer's data must be a data frame.")
  }
  if (!ncol(df) && nrow(df) > .INLINE_CELL_LIMIT) {
    .unserializable(
      where,
      paste0(
        "a layer's data with no columns is written as its row count, up to ",
        .INLINE_CELL_LIMIT,
        " rows; this one has ",
        nrow(df),
        "."
      )
    )
  }
  rec <- .data_to_ir(df, name = paste0("layer", i), where = where)
  if (is.null(rec$values)) {
    .unserializable(
      where,
      paste0(
        "a layer's own data is written inline, up to ",
        .INLINE_CELL_LIMIT,
        " cells of plain columns; put larger data on the plot."
      )
    )
  }
  rec
}

# The number of rows of a layer record's own data `ld` (layer `i`), counted
# from its columns, after checking it is one `.layer_data_to_ir()` writes: a
# record whose `values` holds named columns of equal length, each of plain
# values, or no columns and its row count in `nrow`. Anything else is
# refused naming the field, before a field of the layer is checked against
# its columns or a column is read.
.layer_data_rows <- function(ld, i) {
  where <- paste0("layers[[", i, "]]$data")
  bad <- function(field, what) {
    cli::cli_abort(
      c("Cannot read {.field {field}}.", "x" = "{what}"),
      class = "vellumplot_bad_spec",
      field = field,
      call = NULL
    )
  }
  if (!is.list(ld) || (length(ld) && is.null(names(ld)))) {
    bad(
      where,
      "a layer's data must be a record with its columns under `values`."
    )
  }
  vals <- ld[["values"]]
  if (is.null(vals)) {
    bad(
      where,
      paste(
        "the layer's data is missing: a layer's own data is written inline,",
        "under `values`, and `from_spec(data = )` supplies only the plot's data."
      )
    )
  }
  if (is.list(vals) && !length(vals)) {
    return(.zero_col_rows(ld[["nrow"]], paste0(where, "$nrow")))
  }
  where <- paste0(where, "$values")
  plain <- function(v) {
    is.atomic(v) ||
      (is.list(v) &&
        all(vapply(
          v,
          function(e) is.null(e) || (is.atomic(e) && length(e) <= 1L),
          logical(1)
        )))
  }
  nms <- names(vals)
  if (
    !is.list(vals) ||
      !length(vals) ||
      is.null(nms) ||
      anyNA(nms) ||
      !all(nzchar(nms)) ||
      anyDuplicated(nms) ||
      !all(vapply(vals, plain, logical(1)))
  ) {
    bad(
      where,
      "it must be a record of named columns, each an array of plain values."
    )
  }
  n <- lengths(vals)
  if (length(unique(n)) != 1L) {
    bad(
      where,
      paste0(
        "its columns must all have the same length, not ",
        paste0(names(n), " (", n, ")", collapse = ", "),
        "."
      )
    )
  }
  n[[1]]
}

# The row count `n` of a data record with no columns (read from its `nrow`
# at `where`), checked: a whole number from 0 up to the inline limit
# `.data_to_ir()` writes such a frame inline at. A record without `nrow`,
# as specs written before it was read, has no rows.
.zero_col_rows <- function(n, where) {
  if (is.null(n)) {
    return(0L)
  }
  if (
    !is.numeric(n) ||
      length(n) != 1L ||
      !is.finite(n) ||
      n < 0 ||
      n != round(n) ||
      n > .INLINE_CELL_LIMIT
  ) {
    cli::cli_abort(
      c(
        "Cannot read {.field {where}}.",
        "x" = paste0(
          "data with no columns needs its row count, a whole number from 0 ",
          "to ",
          .INLINE_CELL_LIMIT,
          "."
        )
      ),
      class = "vellumplot_bad_spec",
      field = where,
      call = NULL
    )
  }
  as.integer(n)
}

# --- per-row interactivity ----------------------------------------------------

# A layer's per-row interactive arguments (`tooltip =`, `data_id =`, ...) ->
# IR records. Each is a column (`{field}`) or a constant (`{value}`); a
# tooltip may also be the "title: value" lines of several columns, as a
# Vega-Lite import builds them (`paste0("Name: ", n, "\n", "b: ", b)`), an
# array of `{field, title}`, the form Vega-Lite's tooltip takes. Any other
# expression is code, which a spec does not carry, and is refused.
.interactivity_to_ir <- function(ia) {
  out <- list()
  for (nm in names(ia)) {
    q <- ia[[nm]]
    e <- if (rlang::is_quosure(q)) rlang::quo_get_expr(q) else q
    rec <- if (rlang::is_symbol(e)) {
      list(field = rlang::as_string(e))
    } else if (is.atomic(e) && length(e) == 1L && !is.na(e)) {
      list(value = e)
    } else if (identical(nm, "tooltip")) {
      .tooltip_lines_to_ir(e)
    }
    if (is.null(rec)) {
      .unserializable(
        paste0("layer$interactivity$", nm),
        paste(
          "only a column or a constant serializes (a tooltip may also be",
          "\"title: value\" lines of columns); an expression is code."
        )
      )
    }
    out[[nm]] <- rec
  }
  out
}

# A tooltip expression of "title: value" lines, `paste0("t1: ", f1, "\n",
# "t2: ", f2, ...)` -> the array of `{field, title}` it reads (a title that
# is the field's name left out), or NULL for any other expression.
.tooltip_lines_to_ir <- function(e) {
  if (!rlang::is_call(e, "paste0") || !is.null(names(e))) {
    return(NULL)
  }
  args <- as.list(e)[-1]
  n <- (length(args) + 1L) / 3L
  if (n < 1 || n != round(n)) {
    return(NULL)
  }
  out <- vector("list", n)
  for (k in seq_len(n)) {
    at <- 3L * (k - 1L)
    title <- args[[at + 1L]]
    field <- args[[at + 2L]]
    if (
      !(is.character(title) && length(title) == 1L && endsWith(title, ": ")) ||
        !rlang::is_symbol(field) ||
        (k < n && !identical(args[[at + 3L]], "\n"))
    ) {
      return(NULL)
    }
    field <- rlang::as_string(field)
    title <- substr(title, 1L, nchar(title) - 2L)
    out[[k]] <- if (identical(title, field)) {
      list(field = field)
    } else {
      list(field = field, title = title)
    }
  }
  out
}

# The reverse: the IR records -> the quosures in `env` a layer's
# `interactivity` holds. A column is that symbol, a constant itself, and a
# tooltip's array of fields its "title: value" lines (`.tooltip_from_vl()`),
# which keep the array to export to Vega-Lite as it was. The records may come
# from an untrusted spec: only these shapes are read, so nothing in one
# becomes code beyond column references.
.interactivity_from_ir <- function(rec, env, where, trusted = TRUE) {
  bad <- function(what) {
    if (trusted) {
      cli::cli_abort(
        c("Cannot read {.field {where}}.", "x" = "{what}"),
        class = "vellumplot_bad_spec"
      )
    }
    .unsafe_spec(where, what)
  }
  if (!length(rec)) {
    return(list())
  }
  if (!is.list(rec) || is.null(names(rec)) || !all(nzchar(names(rec)))) {
    bad("it must be a JSON object of interactive arguments.")
  }
  unknown <- setdiff(names(rec), .INTERACT_ARGS)
  if (length(unknown)) {
    bad(paste0("unknown key `", unknown[1], "`."))
  }
  one_string <- function(x) is.character(x) && length(x) == 1L && !is.na(x)
  field_def <- function(d, title = FALSE) {
    is.list(d) &&
      !is.null(names(d)) &&
      all(names(d) %in% c("field", if (title) "title")) &&
      one_string(d$field) &&
      (is.null(d$title) || one_string(d$title))
  }
  out <- list()
  for (nm in names(rec)) {
    d <- rec[[nm]]
    tip <- identical(nm, "tooltip")
    q <- if (field_def(d)) {
      rlang::new_quosure(rlang::sym(d$field), env)
    } else if (
      is.list(d) &&
        identical(names(d), "value") &&
        is.atomic(d$value) &&
        length(d$value) == 1L &&
        !is.na(d$value)
    ) {
      rlang::new_quosure(d$value, env)
    } else if (
      tip &&
        is.list(d) &&
        length(d) &&
        is.null(names(d)) &&
        all(vapply(d, field_def, logical(1), title = TRUE))
    ) {
      tq <- rlang::new_quosure(.tooltip_from_vl(list(tooltip = d)), env)
      attr(tq, "vellumplot_vl_tooltip") <- d
      tq
    }
    if (is.null(q)) {
      bad(paste0(
        "`",
        nm,
        "` must be {\"field\": <column>} or {\"value\": <constant>}",
        if (tip) ", or an array of {\"field\", \"title\"}",
        "."
      ))
    }
    out[[nm]] <- q
  }
  out
}

.layer_from_ir <- function(rec, env, trusted = TRUE, i = 1L) {
  # a stat the compile does not know would fail when the plot is built
  stat <- rec[["stat"]] %||% "identity"
  stats <- .stat_names()
  if (!(is.character(stat) && length(stat) == 1L && stat %in% stats)) {
    where <- paste0("layers[[", i, "]]$stat")
    what <- paste0(
      "it must name a stat: ",
      paste0("\"", stats, "\"", collapse = ", "),
      "."
    )
    if (!trusted) {
      .unsafe_spec(where, what)
    }
    cli::cli_abort(
      c("Cannot read {.field {where}}.", "x" = "{what}"),
      class = "vellumplot_bad_spec"
    )
  }
  .check_layer_ir(rec, stat, i, trusted)
  enc <- list()
  for (nm in names(rec[["encoding"]])) {
    enc[[nm]] <- .channel_from_ir(rec[["encoding"]][[nm]], env)
  }
  # A rule's `x` / `y` is its intercept, as in `mark_rule()`.
  ri <- .rule_intercepts(
    rec[["mark"]],
    enc,
    .values_from_ir(rec[["params"]] %||% list(), trusted)
  )
  layer <- LayerSpec(
    mark = rec[["mark"]],
    encoding = ri$encoding,
    params = ri$params,
    stat = rec[["stat"]] %||% "identity",
    stat_params = .values_from_ir(
      rec[["stat_params"]] %||% list(),
      trusted
    ),
    position = rec[["position"]] %||% "identity",
    blend = rec[["blend"]] %||% "normal",
    z = as.integer(rec[["z"]] %||% 0L),
    effects = lapply(rec[["effects"]] %||% list(), .effect_from_ir),
    interactivity = .interactivity_from_ir(
      rec[["interactivity"]],
      env,
      paste0("layers[[", i, "]]$interactivity"),
      trusted
    ),
    constructor = .constructor_from_ir(rec[["function"]], i, trusted),
    annotation = isTRUE(rec[["annotation"]])
  )
  if (!is.null(rec[["data"]])) {
    .layer_data_rows(rec[["data"]], i)
    layer@data <- .data_from_ir(rec[["data"]], NULL, trusted)
  }
  # a record without one (it was implied, or the spec predates it) takes the
  # constructor its mark and stat point to
  if (!nzchar(layer@constructor)) {
    layer@constructor <- .derived_constructor(layer)
  }
  layer
}

# A layer record's `function` (the layer's constructor; the key is not
# `constructor`, which every JavaScript object already has): a layer
# constructor's name (`.layer_constructors()`), or "" when the record has none.
.constructor_from_ir <- function(ctor, i, trusted = TRUE) {
  if (is.null(ctor)) {
    return("")
  }
  if (!.is_string(ctor) || !ctor %in% .layer_constructors()) {
    where <- paste0("layers[[", i, "]]$function")
    what <- "it must name a vellumplot layer constructor, e.g. \"mark_density\"."
    if (!trusted) {
      .unsafe_spec(where, what)
    }
    cli::cli_abort(
      c("Cannot read {.field {where}}.", "x" = "{what}"),
      class = "vellumplot_bad_spec"
    )
  }
  ctor
}

# The checks a layer constructor makes (`.add_layer()`), on layer record `rec`
# (stat `stat`, known) of a spec: its mark is a registered one, its position
# one the mark supports, and each stat parameter the stat's schema knows
# passes the schema's check. A spec that fails one is refused here, with the
# field it names, rather than when an emitter or a stat trips over it.
.check_layer_ir <- function(rec, stat, i, trusted = TRUE) {
  bad <- function(field, what) {
    where <- paste0("layers[[", i, "]]$", field)
    cli::cli_abort(
      c("Cannot read {.field {where}}.", "x" = "{what}"),
      class = "vellumplot_bad_spec",
      field = where,
      call = NULL
    )
  }
  mark <- rec[["mark"]]
  marks <- names(.mark_registry())
  if (!.is_string(mark) || !mark %in% marks) {
    bad(
      "mark",
      paste0(
        "it must name a mark: ",
        paste0("\"", marks, "\"", collapse = ", "),
        "."
      )
    )
  }
  position <- rec[["position"]] %||% "identity"
  if (!.is_string(position)) {
    bad("position", "it must be a single string.")
  }
  tryCatch(
    .check_position(mark, position, call = NULL),
    error = function(e) bad("position", conditionMessage(e))
  )
  schema <- .stat_spec(stat)$params
  sp <- .values_from_ir(rec[["stat_params"]] %||% list(), trusted)
  for (nm in intersect(names(sp), names(schema))) {
    check <- schema[[nm]]$check
    if (is.null(check) || is.null(sp[[nm]])) {
      next
    }
    tryCatch(
      check(sp[[nm]], nm, NULL),
      error = function(e) {
        bad(
          paste0("stat_params$", nm),
          cli::ansi_strip(paste(
            conditionMessage(e),
            collapse = " "
          ))
        )
      }
    )
  }
  invisible()
}

# --- scales -----------------------------------------------------------------

# Slots whose values must be plain (a colour/shape vector or a palette-name
# string, numeric breaks, etc.). A function (labeller, custom transform) or an
# opaque object (pattern list, transform object) is refused per slot.
.SCALE_SLOTS <- c(
  "domain",
  "palette",
  "name",
  "trans",
  "range",
  "breaks",
  "labels",
  "style",
  "n",
  "na_value",
  "midpoint",
  "date_breaks",
  "date_labels",
  "date_minor_breaks",
  "minor_breaks",
  "guide",
  "expand",
  "drop",
  "oob",
  "show_limits",
  "aesthetics"
)

# A rich label cannot be serialized: one message for labs(), scale names,
# guide titles and break labels.
.RICH_LABEL_HINT <- "a rich label (vl_md(), vl_tex(), vl_plotmath() or a plotmath expression) is not serializable; use a plain string."

# Does `x` hold a rich label (vl_md(), vl_tex(), vl_plotmath()) or a plotmath
# expression, at any depth of a plain list (a guide's `title`)?
.has_rich_label <- function(x) {
  if (.is_rich(x) || is.expression(x) || is.language(x)) {
    return(TRUE)
  }
  is.list(x) && !is.object(x) && any(vapply(x, .has_rich_label, logical(1)))
}

.scale_to_ir <- function(s) {
  out <- list(aesthetic = s@aesthetic)
  # A scale that only carries a guide has no type (the compile infers it);
  # the key is left out rather than written as "", which the schema refuses.
  if (nzchar(s@type)) {
    out$type <- s@type
  }
  where <- paste0("scale(", s@aesthetic, ")$")
  if (!is.null(s@sec_axis)) {
    out$sec_axis <- .sec_axis_to_ir(s@sec_axis, paste0(where, "sec_axis"))
  }
  if (!is.null(s@sec_guide)) {
    out$sec_guide <- .sec_guide_to_ir(s@sec_guide, paste0(where, "sec_guide"))
  }
  for (slot in .SCALE_SLOTS) {
    v <- S7::prop(s, slot)
    if (is.null(v)) {
      next
    }
    # scale_pattern(values = list(pattern_stripe(), ...)): each pattern as its
    # recipe
    if (
      slot == "palette" &&
        is.list(v) &&
        length(v) &&
        all(vapply(v, .is_pattern, NA))
    ) {
      out[[slot]] <- lapply(
        v,
        .pattern_to_ir,
        slot = paste0("scale(", s@aesthetic, ")$palette")
      )
      next
    }
    if (slot == "palette" && is.list(v) && any(vapply(v, .is_pattern, NA))) {
      .unserializable(
        paste0("scale(", s@aesthetic, ")$palette"),
        paste(
          "a pattern scale's values serialize when they are all pattern",
          "objects (from pattern_stripe() and its siblings) or all builder",
          "names; this one mixes patterns with other values."
        )
      )
    }
    if (
      slot %in% .TIME_SCALE_SLOTS && inherits(v, c("Date", "POSIXct", "hms"))
    ) {
      out[[slot]] <- .time_to_ir(v)
      next
    }
    if (!.is_plain(v)) {
      hint <- if (.has_rich_label(v)) {
        # a rich name, guide title or break label: the message labs() gets
        .RICH_LABEL_HINT
      } else if (slot == "trans") {
        "use a transform *name* string like \"log10\", not a transform object."
      } else if (slot %in% c("labels", "breaks", "minor_breaks")) {
        "a labelling/break *function* is not serializable; pass explicit values."
      } else {
        "value is a function or opaque object."
      }
      .unserializable(paste0("scale(", s@aesthetic, ")$", slot), hint)
    }
    if (slot %in% .NAMED_SCALE_SLOTS && is.atomic(v) && !is.null(names(v))) {
      v <- .named_to_ir(
        v,
        paste0("scale(", s@aesthetic, ")$", slot),
        palette = slot == "palette"
      )
    }
    out[[slot]] <- v
  }
  out
}

# A secondary axis (`SecAxisSpec`) -> a plain IR record. Its transform is
# written as it was given (`.sec_source()`): a formula as its text, which may
# use only `.` (a value it refers to by name would not travel with the
# spec), or a scales transform by name. An R function is refused, as a
# function given as limits or breaks is. `name = derive()` is written as
# `name_derived`, and a `dup_axis(labels = waiver())` as `labels_default`.
.sec_axis_to_ir <- function(sec, where) {
  src <- sec@source
  if (is.null(src)) {
    .unserializable(
      paste0(where, "$transform"),
      "a transform given as an R function is not serializable; give it as a formula (`~ . * 2`) or a scales transform (`scales::transform_log10()`)."
    )
  }
  if (!is.null(src$formula)) {
    free <- setdiff(all.vars(rlang::parse_expr(src$formula)), c(".", ".x"))
    if (length(free)) {
      .unserializable(
        paste0(where, "$transform"),
        paste0(
          "the formula refers to `",
          free[[1]],
          "`, which is not stored with the spec; write its value into the formula."
        )
      )
    }
  }
  out <- list(transform = src, dup = isTRUE(sec@dup))
  if (inherits(sec@name, "derived")) {
    out$name_derived <- TRUE
  } else if (!is.null(sec@name)) {
    out$name <- .sec_plain(sec@name, paste0(where, "$name"))
  }
  if (inherits(sec@breaks, c("Date", "POSIXct", "hms"))) {
    out$breaks <- .time_to_ir(sec@breaks)
  } else if (!is.null(sec@breaks)) {
    out$breaks <- .sec_plain(sec@breaks, paste0(where, "$breaks"))
  }
  if (.is_waiver(sec@labels)) {
    out$labels_default <- TRUE
  } else if (!is.null(sec@labels)) {
    out$labels <- .sec_plain(sec@labels, paste0(where, "$labels"))
  }
  if (!is.null(sec@guide)) {
    out$guide <- .sec_guide_to_ir(sec@guide, paste0(where, "$guide"))
  }
  if (!is.null(sec@own_guide)) {
    out$own_guide <- .sec_guide_to_ir(
      sec@own_guide,
      paste0(where, "$own_guide")
    )
  }
  out
}

# A secondary axis's name, breaks or labels as a plain value, or refused
# with the message the primary scale's slot gets.
.sec_plain <- function(v, where) {
  if (.is_plain(v)) {
    return(v)
  }
  .unserializable(
    where,
    if (.has_rich_label(v)) {
      .RICH_LABEL_HINT
    } else {
      "a labelling/break *function* is not serializable; pass explicit values."
    }
  )
}

# A secondary axis's guide (`guides(x.sec = )`, `sec_axis(guide = )`): "none"
# or an axis guide's plain list.
.sec_guide_to_ir <- function(g, where) {
  if (.is_plain(g)) {
    return(g)
  }
  .unserializable(
    where,
    if (.has_rich_label(g)) {
      .RICH_LABEL_HINT
    } else {
      "value is a function or opaque object."
    }
  )
}

# A secondary axis's IR record -> `SecAxisSpec`. The formula is rebuilt as
# the smoothing formulas are: for a trusted spec in the global environment,
# else checked against the allowlist and built in the formula sandbox.
.sec_axis_from_ir <- function(rec, where, trusted = TRUE) {
  bad <- function(what) {
    if (!trusted) {
      .unsafe_spec(where, what)
    }
    cli::cli_abort(
      c("Cannot read {.field {where}}.", "x" = "{what}"),
      class = "vellumplot_bad_spec"
    )
  }
  if (!is.list(rec) || is.null(names(rec))) {
    bad("a secondary axis is a record.")
  }
  src <- rec[["transform"]]
  transform <- if (is.list(src) && rlang::is_string(src[["formula"]])) {
    if (trusted) {
      stats::as.formula(src[["formula"]], env = globalenv())
    } else {
      .parse_safe_expr(
        src[["formula"]],
        paste0(where, "$transform"),
        formula = TRUE
      )
      .safe_formula(src[["formula"]])
    }
  } else if (is.list(src) && rlang::is_string(src[["trans"]])) {
    if (!trusted) {
      .check_safe_trans_name(src[["trans"]], paste0(where, "$transform"))
    }
    tryCatch(
      scales::as.transform(src[["trans"]]),
      error = function(e) {
        bad(paste0("`", src[["trans"]], "` is not a scales transform."))
      }
    )
  } else {
    bad("its `transform` is a `{formula}` or `{trans}` record.")
  }
  if (!is.null(rec[["name"]]) && !rlang::is_string(rec[["name"]])) {
    bad("its `name` is a string.")
  }
  name <- if (isTRUE(rec[["name_derived"]])) {
    structure(list(), class = "derived")
  } else {
    rec[["name"]]
  }
  breaks <- rec[["breaks"]]
  if (.is_time_ir(breaks)) {
    breaks <- .time_from_ir(breaks, paste0(where, "$breaks"), trusted)
  } else if (
    !is.null(breaks) &&
      !isFALSE(breaks) &&
      !is.numeric(breaks) &&
      !is.character(breaks)
  ) {
    bad("its `breaks` are numbers, levels, dates or false to hide them.")
  }
  if (is.integer(breaks)) {
    storage.mode(breaks) <- "double"
  }
  labels <- if (isTRUE(rec[["labels_default"]])) waiver() else rec[["labels"]]
  if (
    !is.null(labels) &&
      !.is_waiver(labels) &&
      !isFALSE(labels) &&
      !is.character(labels)
  ) {
    bad("its `labels` are strings, or false to hide them.")
  }
  SecAxisSpec(
    transform = .as_sec_fun(transform),
    name = name,
    breaks = breaks,
    labels = labels,
    dup = isTRUE(rec[["dup"]]),
    guide = rec[["guide"]],
    own_guide = rec[["own_guide"]],
    source = .sec_source(transform)
  )
}

# Scale slots whose element names carry meaning: a manual palette keyed by level
# and labels keyed by break. `jsonlite` drops the names of an atomic vector, so
# a named one is written as a JSON object, the form a named pattern
# palette already takes; an unnamed one stays an array.
.NAMED_SCALE_SLOTS <- c("palette", "labels")

# A named atomic vector -> a named list (a JSON object), refusing names an
# object cannot hold faithfully: empty, missing or repeated keys. A manual
# `palette` that names some values is looked up by name and leaves its
# unnamed values unused (`.palette_for_levels()`, as in ggplot2), so only
# its named values are written; one that names none stays a plain array.
.named_to_ir <- function(v, slot, palette = FALSE) {
  nms <- names(v)
  partial <- anyNA(nms) || !all(nzchar(nms))
  if (palette && partial) {
    keep <- !is.na(nms) & nzchar(nms)
    if (!any(keep)) {
      return(unname(v))
    }
    v <- v[keep]
    nms <- names(v)
    partial <- FALSE
  }
  if (partial || anyDuplicated(nms)) {
    .unserializable(
      slot,
      paste(
        "a partly named or repeat-named vector is not serializable;",
        "name every value once, or none."
      )
    )
  }
  as.list(v)
}

# The reverse: a JSON object of scalars (a named list) -> the named atomic
# vector, a `null` (NA) entry kept in place. Anything else passes through.
.named_from_ir <- function(v) {
  scalar <- function(e) is.null(e) || (is.atomic(e) && length(e) == 1L)
  if (!is.list(v) || is.null(names(v)) || !all(vapply(v, scalar, NA))) {
    return(v)
  }
  v[vapply(v, is.null, NA)] <- NA
  unlist(v)
}

# Scale slots that may hold dates, date-times or times of day: the limits and
# breaks (major or minor) of a date scale (`scale_x_date(limits = <Date>)`,
# `scale_colour_datetime(breaks = <POSIXct>)`, `scale_x_time(limits = <hms>)`).
.TIME_SCALE_SLOTS <- c("domain", "breaks", "minor_breaks")

# A Date or POSIXct vector -> a record tagged with its class, the values as
# text, as inline data columns are written (`.data_to_ir()`): a date as
# `YYYY-MM-DD`, a date-time as its UTC wall clock with its display zone
# alongside, so the instant and the axis labels both survive. A time of day
# (`hms`) is its seconds, as JSON writes an `hms` as text it cannot read back.
# The values stay an array when there is one (`I()`), as the schema wants,
# where `auto_unbox` would write a lone break as a scalar.
.time_to_ir <- function(v) {
  if (inherits(v, "Date")) {
    return(list(.Date = I(as.character(v))))
  }
  if (inherits(v, "hms")) {
    return(list(.hms = I(as.numeric(v))))
  }
  out <- list(.POSIXct = I(format(v, "%Y-%m-%d %H:%M:%OS6", tz = "UTC")))
  # the display zone: "" for the session's (no `tzone`), which a record with
  # no `tz` would read back as UTC
  out$tz <- attr(v, "tzone")[1] %||% ""
  out
}

# The tags `.time_to_ir()` writes.
.TIME_TAGS <- c(".Date", ".POSIXct", ".hms")

# The scale types whose limits (`domain`) are a range, `c(min, max)`.
.RANGE_SCALE_TYPES <- c(
  "continuous",
  "binned",
  "area",
  "date",
  "datetime",
  "time"
)

# Seconds as a time of day (`hms`), built directly: hms is only suggested.
.new_hms <- function(secs) {
  structure(as.numeric(secs), class = c("hms", "difftime"), units = "secs")
}

# Is `v` a record tagged as `.time_to_ir()` tags one (`.Date`, `.POSIXct` or
# `.hms`)? `.time_from_ir()` then checks the rest of it.
.is_time_ir <- function(v) {
  is.list(v) &&
    !is.null(names(v)) &&
    any(names(v) %in% .TIME_TAGS)
}

# The reverse: a tagged record -> the Date, POSIXct or hms vector (a `null`
# entry, an open limit, back to NA). The record may come from an untrusted
# spec, so its shape is checked first: one tag holding an array, an optional
# `tz` that names an Olson time zone or is "" (the session's zone), and
# values that are wholly a date (`YYYY-MM-DD`) or a date-time (`YYYY-MM-DD
# hh:mm:ss`, or epoch milliseconds, as Vega-Lite writes them), or "Inf" or
# "-Inf". A date-time with no `tz` is in UTC. `where` locates it in an error.
.time_from_ir <- function(v, where = "scale", trusted = TRUE) {
  bad <- function(what) {
    if (trusted) {
      cli::cli_abort(
        c("Cannot read {.field {where}}.", "x" = "{what}"),
        class = "vellumplot_bad_spec"
      )
    }
    .unsafe_spec(where, what)
  }
  tags <- intersect(names(v), .TIME_TAGS)
  extra <- setdiff(names(v), c(.TIME_TAGS, "tz"))
  if (length(tags) != 1L || length(extra) || !all(nzchar(names(v)))) {
    bad(paste(
      "a date record holds one of `.Date`, `.POSIXct` or `.hms`, and `tz`;",
      "it has",
      paste0("`", names(v), "`", collapse = ", "),
      "."
    ))
  }
  # (a scalar, from a file older than the array-only schema, reads as one)
  vals <- v[[tags]]
  if (inherits(vals, "AsIs")) {
    vals <- unclass(vals)
  }
  # an array: a JSON object under the tag would be read value by value
  if (!is.null(names(vals))) {
    bad(paste0("`", tags, "` must be an array of values, not an object."))
  }
  # one value or null per element, as a JSON array of scalars arrives
  scalars <- function(ok, what, na) {
    if (!is.list(vals)) {
      return(vals)
    }
    if (!all(vapply(vals, function(e) is.null(e) || ok(e), logical(1)))) {
      bad(what)
    }
    unlist(lapply(vals, function(e) e %||% na), use.names = FALSE)
  }
  if (identical(tags, ".hms")) {
    what <- "times of day must be numbers of seconds or null."
    vals <- scalars(
      function(e) is.numeric(e) && length(e) == 1L,
      what,
      NA_real_
    )
    if (!(is.numeric(vals) || (is.logical(vals) && all(is.na(vals))))) {
      bad(what)
    }
    return(.new_hms(as.numeric(vals)))
  }
  tz <- v[["tz"]]
  if (
    !is.null(tz) &&
      !(is.character(tz) &&
        length(tz) == 1L &&
        (identical(tz, "") || tz %in% OlsonNames()))
  ) {
    bad("`tz` must name a time zone in `OlsonNames()`, or be \"\" (local).")
  }
  dated <- identical(tags, ".Date")
  what <- if (dated) {
    "dates must be strings or null."
  } else {
    "date-times must be strings, numbers (epoch milliseconds) or null."
  }
  one <- function(e) {
    length(e) == 1L && (is.character(e) || (!dated && is.numeric(e)))
  }
  # text and numbers in one array: JSON reads `[0, "2020-01-01"]` as text
  # throughout, so a number-shaped text among date-times says so too
  mixed <- paste(
    "date-times must be all text or all numbers (epoch milliseconds);",
    "this array mixes the two."
  )
  if (
    !dated &&
      is.list(vals) &&
      any(vapply(vals, is.character, logical(1))) &&
      any(vapply(vals, is.numeric, logical(1)))
  ) {
    bad(mixed)
  }
  vals <- scalars(one, what, NA)
  ok_type <- is.character(vals) ||
    (!dated && is.numeric(vals)) ||
    (is.logical(vals) && all(is.na(vals)))
  if (!ok_type) {
    bad(what)
  }
  if (
    !dated &&
      is.character(vals) &&
      any(grepl("^-?[0-9.]+([eE][-+]?[0-9]+)?$", vals))
  ) {
    bad(mixed)
  }
  if (is.numeric(vals)) {
    # JavaScript dates, which Vega-Lite's epoch milliseconds are, reach
    # 8.64e15 ms either side of 1970
    if (any(!is.na(vals) & !(is.finite(vals) & abs(vals) <= 8.64e15))) {
      bad(paste(
        "epoch milliseconds must lie within 8.64e15 of 0, the range of a",
        "JavaScript date."
      ))
    }
    x <- .POSIXct(vals / 1000, tz = "UTC")
  } else {
    vals <- as.character(vals)
    # the whole text must be a date (`YYYY-MM-DD`) or a date-time
    # (`YYYY-MM-DD hh:mm[:ss[.fff]]`), as `.time_to_ir()` writes them:
    # as.Date() and as.POSIXct() would read "2020-01-01junk" as a date
    re <- if (dated) {
      "^\\d{4}-\\d{2}-\\d{2}$"
    } else {
      "^\\d{4}-\\d{2}-\\d{2}[ T]\\d{2}:\\d{2}(:\\d{2}(\\.\\d+)?)?$"
    }
    # an infinite date or date-time (an annotation at the panel's edge) is
    # written as R prints it, "Inf" or "-Inf"
    inf <- !is.na(vals) & vals %in% c("Inf", "-Inf")
    shaped <- is.na(vals) | grepl(re, vals)
    x <- if (dated) {
      as.Date(ifelse(shaped, vals, NA_character_), format = "%Y-%m-%d")
    } else {
      txt <- sub("T", " ", ifelse(shaped, vals, NA_character_), fixed = TRUE)
      # a clock time without seconds reads at :00
      txt <- ifelse(nchar(txt) == 16L, paste0(txt, ":00"), txt)
      as.POSIXct(txt, tz = "UTC", format = "%Y-%m-%d %H:%M:%OS")
    }
    if (any(inf)) {
      num <- unclass(x)
      num[inf] <- ifelse(vals[inf] == "Inf", Inf, -Inf)
      x <- if (dated) .Date(num) else .POSIXct(num, tz = "UTC")
    }
    unread <- !is.na(vals) & is.na(x)
    if (any(unread)) {
      bad(paste0(
        "`",
        vals[unread][1],
        "` is not a ",
        if (dated) "date (YYYY-MM-DD)" else "date-time (YYYY-MM-DD hh:mm:ss)",
        "."
      ))
    }
  }
  if (!is.null(tz)) {
    attr(x, "tzone") <- tz
  }
  x
}

.scale_from_ir <- function(rec, i = 1L, trusted = TRUE) {
  args <- rec[intersect(names(rec), c("aesthetic", "type", .SCALE_SLOTS))]
  if (!trusted) {
    .check_safe_trans_name(args[["trans"]], paste0("scales[[", i, "]]$trans"))
  }
  for (slot in intersect(names(args), .TIME_SCALE_SLOTS)) {
    if (.is_time_ir(args[[slot]])) {
      args[[slot]] <- .time_from_ir(
        args[[slot]],
        paste0("scales[[", i, "]]$", slot),
        trusted
      )
    }
  }
  # A continuous, binned or time scale's limits are two values (an end may
  # be null). JSON reads `[5]` and `5` alike, so one value, a date record's
  # too, is refused here, naming the field, rather than failing in training.
  if (
    !is.null(args[["domain"]]) &&
      isTRUE(args[["type"]] %in% .RANGE_SCALE_TYPES) &&
      length(args[["domain"]]) != 2L
  ) {
    where <- paste0("scales[[", i, "]]$domain")
    what <- "the limits of a continuous or time scale are two values."
    if (!trusted) {
      .unsafe_spec(where, what)
    }
    cli::cli_abort(
      c("Cannot read {.field {where}}.", "x" = "{what}"),
      class = "vellumplot_bad_spec"
    )
  }
  pal <- args[["palette"]]
  if (is.list(pal) && length(pal) && all(vapply(pal, .is_pattern_ir, NA))) {
    args[["palette"]] <- lapply(pal, function(p) {
      .pattern_from_ir(p[[".pattern"]])
    })
  }
  for (slot in intersect(names(args), .NAMED_SCALE_SLOTS)) {
    args[[slot]] <- .named_from_ir(args[[slot]])
  }
  # JSON has no integer/double distinction: `n` is a class count, but every
  # other numeric slot (limits, breaks, range, expand, midpoint) is a double
  # that `jsonlite` reads back as integer when it holds whole numbers. The
  # storage mode is set in place so a named palette keeps its names.
  for (slot in names(args)) {
    if (identical(slot, "n")) {
      args[[slot]] <- as.integer(args[[slot]])
    } else if (is.integer(args[[slot]])) {
      storage.mode(args[[slot]]) <- "double"
    }
  }
  # `[[` matches a key exactly: `$` would read `sec_axis_x` as `sec_axis`,
  # past the checks that name the key.
  if (!is.null(rec[["sec_axis"]])) {
    args[["sec_axis"]] <- .sec_axis_from_ir(
      rec[["sec_axis"]],
      paste0("scales[[", i, "]]$sec_axis"),
      trusted
    )
  }
  if (!is.null(rec[["sec_guide"]])) {
    args[["sec_guide"]] <- rec[["sec_guide"]]
  }
  do.call(ScaleSpec, args)
}

# --- coord ------------------------------------------------------------------

# Every `CoordSpec` slot except `kind` (which is handled explicitly). Single
# source for both directions so a new coord slot round-trips without editing two
# hand-written lists.
.COORD_SLOTS <- c(
  "xlim",
  "ylim",
  "ratio",
  "theta",
  "start",
  "end",
  "direction",
  "reverse",
  "rmin",
  "expand",
  "radial",
  "expand_sides",
  "crs",
  "graticule",
  "xtrans",
  "ytrans"
)

# Every `MarginalSpec` slot. Single source for both serialize directions; the
# reader rebuilds via the constructor, so its defaults (not a second hand-written
# list) fill any absent field.
.MARGINAL_FIELDS <- c("type", "sides", "size", "adjust", "bins", "group")

.coord_to_ir <- function(co) {
  for (slot in c("xtrans", "ytrans")) {
    v <- S7::prop(co, slot)
    if (!is.null(v) && !is.character(v)) {
      .unserializable(
        paste0("coord$", slot),
        "a custom transform object is not serializable; use a transform name."
      )
    }
  }
  if (!is.null(co@crs) && !(is.numeric(co@crs) || is.character(co@crs))) {
    .unserializable(
      "coord$crs",
      "an sf CRS object is not serializable; pass an EPSG code or string."
    )
  }
  out <- list(kind = co@kind)
  for (slot in .COORD_SLOTS) {
    v <- S7::prop(co, slot)
    # (an unreversed coord leaves `reverse` out, as specs before it did)
    if (!is.null(v) && !(slot == "reverse" && identical(v, "none"))) {
      out[[slot]] <- v
    }
  }
  out
}

.coord_from_ir <- function(rec, trusted = TRUE) {
  args <- rec[intersect(names(rec), c("kind", .COORD_SLOTS))]
  if (!trusted) {
    for (slot in c("xtrans", "ytrans")) {
      .check_safe_trans_name(args[[slot]], paste0("coord$", slot))
    }
  }
  # JSON has no integer/double distinction, and `jsonlite` reads a whole number
  # back as an integer -- so every coord's defaults (`start = 0`,
  # `direction = 1`, `rmin = 0`) fail CoordSpec's <double> props. No coord slot
  # is integer-typed, so widen every integer back to double.
  for (slot in names(args)) {
    if (is.integer(args[[slot]])) {
      args[[slot]] <- as.double(args[[slot]])
    }
  }
  # A polar spec saved before coords recorded `expand` drew both axes
  # padded, coord_polar() as well as coord_radial(); it loads with the
  # padding it was saved with.
  if (identical(args$kind, "polar") && is.null(args$expand)) {
    args$expand <- TRUE
  }
  do.call(CoordSpec, args)
}

# --- facet ------------------------------------------------------------------

# A column with a non-syntactic name is written in backticks (`` `a-b` ``),
# so reading it back does not parse it as code.
.facet_side_to_ir <- function(qs) {
  vapply(
    qs,
    function(q) {
      e <- rlang::quo_get_expr(q)
      if (is.symbol(e)) deparse(e, backtick = TRUE) else rlang::as_label(e)
    },
    character(1),
    USE.NAMES = FALSE
  )
}

.facet_to_ir <- function(f) {
  labeller <- NULL
  if (!is.null(f@labeller)) {
    # The declarative labellers (label_value, label_both, label_wrap_gen(),
    # as_labeller() over a lookup table) carry a description; an arbitrary
    # function does not.
    labeller <- .labeller_spec(f@labeller)
    if (is.null(labeller)) {
      .unserializable(
        "facet labeller",
        paste(
          "A custom labeller function cannot be carried by the spec; use",
          "label_value, label_both, label_wrap_gen() or a lookup table."
        )
      )
    }
  }
  out <- list(type = f@type)
  rows <- .facet_side_to_ir(f@rows)
  cols <- .facet_side_to_ir(f@cols)
  if (length(rows)) {
    out$rows <- as.list(rows)
  }
  if (length(cols)) {
    out$cols <- as.list(cols)
  }
  # The names given in `vars(Group = x)` label the strips; one entry per
  # variable, "" for an unnamed one, and left out when none is named.
  out$row_names <- .facet_side_names_to_ir(f@rows)
  out$col_names <- .facet_side_names_to_ir(f@cols)
  if (!is.null(f@ncol)) {
    out$ncol <- f@ncol
  }
  if (!is.null(f@nrow)) {
    out$nrow <- f@nrow
  }
  if (!is.null(labeller)) {
    out$labeller <- labeller
  }
  if (!identical(f@space, "fixed")) {
    out$space <- f@space
  }
  out
}

# The names of one side's facet quosures for the spec, or NULL when none is
# named.
.facet_side_names_to_ir <- function(qs) {
  nms <- names(qs)
  if (is.null(nms) || !any(nzchar(nms))) {
    return(NULL)
  }
  as.list(nms)
}

# Give the facet quosures `qs` read from a spec their recorded names `nms`
# (`.facet_side_names_to_ir()`), when there are as many.
.facet_side_names_from_ir <- function(qs, nms) {
  nms <- unlist(nms, use.names = FALSE)
  if (is.character(nms) && length(nms) == length(qs)) {
    names(qs) <- nms
  }
  qs
}

# A facet field as the plain column name a backticked symbol names
# (`` `my var` `` -> `my var`), for exports that refer to data columns;
# anything else as it is.
.facet_field_name <- function(field) {
  if (!is.character(field) || length(field) != 1L) {
    return(field)
  }
  e <- tryCatch(rlang::parse_expr(field), error = function(err) NULL)
  if (is.symbol(e)) as.character(e) else field
}

# A facet entry as the expression it reads: a column of the data (`columns`)
# written as it is, which a spec from before non-syntactic columns were
# backticked holds (`a-b`, not `` `a-b` ``), and else the parsed text.
.facet_entry_expr <- function(t, columns = NULL) {
  e <- tryCatch(rlang::parse_expr(t), error = function(err) NULL)
  if (
    is.null(e) ||
      (!is.symbol(e) && is.character(columns) && t %in% columns)
  ) {
    return(rlang::sym(t))
  }
  e
}

.facet_side_from_ir <- function(x, env, columns = NULL) {
  if (is.null(x)) {
    return(list())
  }
  lapply(unlist(x, use.names = FALSE), function(t) {
    # A non-syntactic facet field (e.g. "Miles per Gallon", routine from a
    # Vega-Lite import) does not parse as an expression; it is read as a bare
    # column name, mirroring the channel field/expr split.
    rlang::new_quosure(.facet_entry_expr(t, columns), env = env)
  })
}

.facet_from_ir <- function(rec, env, columns = NULL, trusted = TRUE) {
  for (side in c("rows", "cols")) {
    vars <- unlist(rec[[side]], use.names = FALSE)
    empty <- which(is.character(vars) & !nzchar(vars))
    if (length(empty)) {
      where <- paste0("facet$", side, "[[", empty[1], "]]")
      what <- "a facet variable must not be empty."
      if (!trusted) {
        .unsafe_spec(where, what)
      }
      cli::cli_abort(
        c("Cannot read {.field {where}}.", "x" = "{what}"),
        class = "vellumplot_bad_spec"
      )
    }
  }
  FacetSpec(
    type = rec[["type"]],
    rows = .facet_side_names_from_ir(
      .facet_side_from_ir(rec[["rows"]], env, columns),
      rec[["row_names"]]
    ),
    cols = .facet_side_names_from_ir(
      .facet_side_from_ir(rec[["cols"]], env, columns),
      rec[["col_names"]]
    ),
    ncol = if (!is.null(rec[["ncol"]])) as.integer(rec[["ncol"]]) else NULL,
    nrow = if (!is.null(rec[["nrow"]])) as.integer(rec[["nrow"]]) else NULL,
    labeller = if (!is.null(rec[["labeller"]])) {
      .labeller_from_spec(rec[["labeller"]])
    },
    space = rec[["space"]] %||% "fixed"
  )
}

# --- theme ------------------------------------------------------------------

# Theme is styling, orthogonal to the data spec. It round-trips by *preset name*
# (tagged on each theme_*() output), the preset constructor's arguments that
# differ from its defaults (`base_size`, `base_family`), plus the plain scalar
# settings. Element-level
# customisation (custom `element_*()` overrides, a sketch) is dropped with a
# warning -- it cannot be expressed in a portable spec, and is not what an LLM /
# Vega-Lite consumer needs.
.theme_to_ir <- function(theme, call = rlang::caller_env()) {
  if (is.null(theme)) {
    return(NULL)
  }
  if (!is.null(theme[["sketch"]])) {
    .unserializable(
      "theme$sketch",
      "a hand-drawn theme is styling and cannot be serialized.",
      call = call
    )
  }
  # Deferred theme() tweaks on an unthemed plot keep no base theme:
  # they serialize as `deferred: true` plus the settings they set, so the read
  # plot is unthemed again and picks its default (the brand under
  # `options(vellumplot.brand)`) when drawn. `preset` stays "gray" so a reader
  # that predates `deferred` still rebuilds a gray-themed plot.
  deferred <- .is_theme_tweak(theme)
  if (deferred) {
    theme <- .theme_replay(list(), theme)
  }
  preset <- attr(theme, "vp_preset") %||% "gray"
  settings <- theme[intersect(names(theme), .theme_setting_names)]
  # a relative tick length (`rel()`) is written as `list(rel = x)`
  settings <- lapply(settings, function(v) {
    if (.is_rel(v)) list(rel = unclass(v)) else v
  })
  # keep only plain settings (all are, defensively).
  settings <- settings[vapply(settings, .is_plain, logical(1))]
  out <- list(preset = preset)
  preset_args <- attr(theme, "vp_preset_args")
  if (length(preset_args)) {
    # written only as a reader takes them back (a vector `base_size` would
    # not read)
    bad <- .preset_args_problem(preset_args)
    if (!is.null(bad)) {
      .unserializable("theme$preset_args", bad, call = call)
    }
    out$preset_args <- preset_args
  }
  out$settings <- settings
  if (deferred) {
    out$deferred <- TRUE
  }
  out
}

# The pristine theme a preset name and its constructor arguments build (before
# any user customisation), used to rebuild on read and to detect dropped
# customisations on write.
.preset_theme <- function(preset, args = NULL) {
  builder <- switch(
    preset,
    gray = theme_gray,
    minimal = theme_minimal,
    bw = theme_bw,
    classic = theme_classic,
    void = theme_void,
    light = theme_light,
    dark = theme_dark,
    linedraw = theme_linedraw,
    cyberpunk = theme_cyberpunk,
    theme_gray
  )
  do.call(builder, c(list(vplot(data.frame())), args))@theme
}

# The bounds on a preset's arguments in a spec: a `base_size` in points
# from 1 to `.MAX_SIZE_ARG`, and a `base_family` of at most 200 characters
# (font family names are short; a long one is no font).
.MIN_BASE_SIZE <- 1
.MAX_BASE_FAMILY <- 200L

# What is wrong with preset constructor arguments `args` (`base_size`,
# `base_family`), as a message, or NULL when nothing is.
.preset_args_problem <- function(args) {
  size <- args[["base_size"]]
  if (
    !is.null(size) &&
      !(is.numeric(size) &&
        length(size) == 1L &&
        is.finite(size) &&
        size >= .MIN_BASE_SIZE &&
        size <= .MAX_SIZE_ARG)
  ) {
    return(paste0(
      "`base_size` must be one number from ",
      .MIN_BASE_SIZE,
      " to ",
      format(.MAX_SIZE_ARG, scientific = FALSE),
      "."
    ))
  }
  family <- args[["base_family"]]
  if (
    !is.null(family) &&
      !(is.character(family) && length(family) == 1L && !is.na(family))
  ) {
    return("`base_family` must be one string.")
  }
  if (!is.null(family) && nchar(family, "chars") > .MAX_BASE_FAMILY) {
    return(paste0(
      "`base_family` must be at most ",
      .MAX_BASE_FAMILY,
      " characters."
    ))
  }
  NULL
}

# The preset constructor arguments a theme record carries, checked: only
# `base_size` and `base_family`, within `.preset_args_problem()`'s bounds.
.preset_args_from_ir <- function(args, trusted = TRUE) {
  if (is.null(args) || !length(args)) {
    return(NULL)
  }
  where <- "theme$preset_args"
  refuse <- function(what) {
    if (!trusted) {
      .unsafe_spec(where, what)
    }
    cli::cli_abort(
      c("Cannot read {.field {where}}.", "x" = "{what}"),
      class = "vellumplot_bad_spec"
    )
  }
  if (!trusted) {
    .check_spec_keys(args, c("base_size", "base_family"), where)
  }
  if (!is.list(args) || is.null(names(args))) {
    refuse("it must be a JSON object.")
  }
  args <- args[intersect(names(args), c("base_size", "base_family"))]
  bad <- .preset_args_problem(args)
  if (!is.null(bad)) {
    refuse(bad)
  }
  size <- args[["base_size"]]
  if (!is.null(size)) {
    args$base_size <- as.double(size)
  }
  args
}

.theme_from_ir <- function(rec, trusted = TRUE) {
  if (is.null(rec)) {
    return(NULL)
  }
  # A setting with a fixed vocabulary is checked on the way in, so a
  # hand-edited spec fails here and not mid-render.
  if (!is.null(rec$settings[["strip.clip"]])) {
    .check_strip_clip(rec$settings[["strip.clip"]], call = NULL)
  }
  if (!is.null(rec$settings[["strip.placement"]])) {
    .check_strip_placement(rec$settings[["strip.placement"]], call = NULL)
  }
  for (nm in c("plot.title.position", "plot.caption.position")) {
    if (!is.null(rec$settings[[nm]])) {
      .check_band_position(rec$settings[[nm]], nm, call = NULL)
    }
  }
  rec$settings <- lapply(rec$settings, function(v) {
    if (is.list(v) && identical(names(v), "rel")) rel(unlist(v$rel)) else v
  })
  # A deferred tweak comes back as one: its settings on no base theme.
  if (isTRUE(rec$deferred)) {
    if (!length(rec$settings)) {
      return(NULL)
    }
    return(.theme_add_tweak(NULL, rec$settings, unblank = FALSE))
  }
  # Rebuild the complete theme from the preset name and its arguments, then
  # merge the scalar settings back in.
  th <- .preset_theme(
    rec$preset,
    .preset_args_from_ir(rec[["preset_args"]], trusted)
  )
  if (length(rec$settings)) {
    th <- .merge_theme(th, rec$settings)
  }
  th
}

# --- data -------------------------------------------------------------------

# Rows*cols at or below this are inlined as `values`; larger frames are stored by
# reference (name + hash + schema) and must be supplied to `from_spec(data=)`.
.INLINE_CELL_LIMIT <- 5000L

# A stable content hash of a data frame (order- and column-name-sensitive).
# `rlang::hash()` (already a dependency) is a fast xxHash of any R object; it is
# a change-detection fingerprint, not a cryptographic guarantee.
.data_hash <- function(df) {
  if (is.null(df) || !nrow(df)) {
    return("empty")
  }
  rlang::hash(list(names(df), df))
}

# `where` names the data in a refusal of a column that has no spec form;
# without it (a manifest, a Vega-Lite export) such a column is written as
# it is.
.data_to_ir <- function(df, name = "data", where = NULL) {
  if (is.null(df)) {
    return(NULL)
  }
  # a frame of no columns counts as one column, so its rows are inlined up to
  # the same limit and read back from `nrow`
  ncell <- as.numeric(nrow(df)) * max(1, as.numeric(ncol(df)))
  atomic_cols <- all(vapply(
    df,
    function(col) is.atomic(col) && !inherits(col, "sfc"),
    logical(1)
  ))
  out <- list(
    name = name,
    hash = .data_hash(df),
    nrow = nrow(df),
    columns = as.list(names(df))
  )
  if (atomic_cols && ncell <= .INLINE_CELL_LIMIT) {
    # row names that are names (mtcars' car models) are data too: a manifest
    # hashes them. Integer row names are only the row count, and no rows
    # have none.
    rn <- attr(df, "row.names")
    if (is.character(rn) && length(rn)) {
      out$row_names <- rn
    }
    # inline column-wise; Date/POSIXct/factor become character with a type tag so
    # they rebuild faithfully. Factor levels ride a parallel list (not an
    # attribute, which JSON would drop).
    cols <- list()
    types <- list()
    levs <- list()
    tzs <- list()
    units <- list()
    for (nm in names(df)) {
      col <- df[[nm]]
      if (inherits(col, "Date")) {
        types[[nm]] <- "Date"
        cols[[nm]] <- as.character(col)
      } else if (inherits(col, "hms")) {
        # a time of day as its seconds: JSON would write it as text
        types[[nm]] <- "hms"
        cols[[nm]] <- as.numeric(col)
      } else if (inherits(col, "difftime")) {
        # a duration as its number, in the units it was given in
        types[[nm]] <- "difftime"
        cols[[nm]] <- as.numeric(col)
        units[[nm]] <- units(col)
      } else if (inherits(col, "POSIXct")) {
        types[[nm]] <- "POSIXct"
        cols[[nm]] <- format(col, "%Y-%m-%d %H:%M:%OS6", tz = "UTC")
        # Values are stored as the UTC wall-clock (instant-preserving); keep the
        # original display zone so axis labels read the same after a round-trip.
        # (written "" for the session's zone, which no entry would read
        # back as UTC)
        tzs[[nm]] <- attr(col, "tzone")[1] %||% ""
      } else if (is.factor(col)) {
        # `ordered` before `factor`: an ordered factor is also a factor, but its
        # ordering must survive (else an ordinal scale degrades to nominal).
        types[[nm]] <- if (is.ordered(col)) "ordered" else "factor"
        cols[[nm]] <- as.character(col)
        levs[[nm]] <- levels(col)
      } else {
        if (!is.null(where)) {
          .check_plain_column(col, paste0(where, "$values$", nm))
        }
        types[[nm]] <- typeof(col)
        cols[[nm]] <- col
      }
    }
    out$values <- cols
    out$value_types <- types
    if (length(levs)) {
      out$value_levels <- levs
    }
    if (length(tzs)) {
      out$value_tz <- tzs
    }
    if (length(units)) {
      out$value_units <- units
    }
  }
  out
}

# A column the inline writer stores as it is must be a plain logical,
# number or text vector; any other class or type (a `units` or `vctrs`
# vector, complex numbers) has no JSON form that reads back, so it is
# refused rather than written as something else.
.check_plain_column <- function(col, slot, call = rlang::caller_env()) {
  if (isFALSE(.spec_state$check_columns)) {
    return(invisible())
  }
  cls <- setdiff(oldClass(col), c("AsIs", "glue", "character", "integer64"))
  if (
    length(cls) ||
      !typeof(col) %in% c("logical", "integer", "double", "character")
  ) {
    what <- if (length(cls)) {
      paste0("a column of class ", paste(oldClass(col), collapse = "/"))
    } else {
      paste0("a column of type ", typeof(col))
    }
    .unserializable(
      slot,
      paste0(
        what,
        " has no spec form; convert it to numbers, text, a factor, a date ",
        "or a date-time first."
      ),
      call = call
    )
  }
  invisible()
}

# State of the spec writer for the current call: `check_columns = FALSE`
# (set by `.as_spec_unchecked()`) writes data columns of any class as they
# are, for an in-session hash that never becomes JSON.
.spec_state <- new.env(parent = emptyenv())

# Record the calling frame `env`, an exported function that writes a spec,
# as the call the refusals raised while the spec is written name
# (`.unserializable()`), until that function returns. A nested call (the
# `as_spec()` inside `spec_to_json()`) keeps the outer one.
.spec_enter <- function(env = parent.frame()) {
  if (!is.null(.spec_state$call)) {
    return(invisible())
  }
  .spec_state$call <- env
  do.call(
    base::on.exit,
    list(quote(rm("call", envir = .spec_state)), add = TRUE),
    envir = env
  )
  invisible()
}

# `as_spec()` without the refusal of data columns that have no spec form.
# A manifest hashes this spec: a column it cannot write must not turn the
# hash into the layer skeleton that other plots share.
.as_spec_unchecked <- function(plot) {
  old <- .spec_state$check_columns
  .spec_state$check_columns <- FALSE
  on.exit(.spec_state$check_columns <- old, add = TRUE)
  as_spec(plot)
}

# The units a duration column of a spec may name, those `difftime()` takes.
.DIFFTIME_UNITS <- c("secs", "mins", "hours", "days", "weeks")

.data_from_ir <- function(rec, supplied, trusted = TRUE) {
  # Supplied data wins whether or not the spec carries a data block -- checked
  # first so `from_spec(spec, data = df)` also works for a spec with NO data
  # section (an encoding-only spec). Returning NULL for a missing block first
  # would silently drop the supplied data and fail later in compile with an
  # opaque "argument must be coercible to non-negative integer".
  if (!is.null(supplied)) {
    return(supplied)
  }
  if (is.null(rec)) {
    return(NULL)
  }
  if (is.null(rec$values)) {
    cli::cli_abort(
      c(
        "This spec stores its data {.emph by reference} ({.val {rec$name}}, hash {.val {rec$hash}}).",
        "i" = "Supply the data frame: {.code from_spec(spec, data = your_df)}."
      ),
      class = "vellumplot_missing_data"
    )
  }
  types <- rec$value_types %||% list()
  levs <- rec$value_levels %||% list()
  tzs <- rec$value_tz %||% list()
  units <- rec$value_units %||% list()
  cols <- lapply(names(rec$values), function(nm) {
    v <- unlist(rec$values[[nm]], use.names = FALSE)
    where <- paste0("data$values$", nm)
    switch(
      types[[nm]] %||% "",
      # Dates and date-times go through the scale reader, which reads only a
      # whole `YYYY-MM-DD` (`hh:mm:ss`) and refuses a zone outside
      # `OlsonNames()`: `as.Date()` would read "2020-01-01junk" as a date.
      Date = .time_from_ir(list(.Date = v), where, trusted),
      hms = .time_from_ir(list(.hms = v), where, trusted),
      # Restore the instant from UTC, then re-stamp the original display zone (an
      # attribute-only change, so the instant is unchanged).
      POSIXct = .time_from_ir(
        c(list(.POSIXct = v), if (!is.null(tzs[[nm]])) list(tz = tzs[[nm]])),
        where,
        trusted
      ),
      difftime = .difftime_from_ir(v, units[[nm]], nm),
      factor = factor(v, levels = levs[[nm]] %||% unique(v)),
      ordered = factor(v, levels = levs[[nm]] %||% unique(v), ordered = TRUE),
      # JSON collapses integer/logical to double/character on the way out, so
      # restore the recorded `typeof()` (write path stores it) or the column
      # comes back a different type -- changing the data hash and any
      # is.integer()/is.logical()-dependent stat.
      integer = as.integer(v),
      logical = as.logical(v),
      double = as.double(v),
      character = as.character(v),
      v
    )
  })
  names(cols) <- names(rec$values)
  if (!length(cols)) {
    # no columns: the rows are only counted (`nrow`), as `.data_to_ir()`
    # writes them
    n <- .zero_col_rows(rec$nrow, "data$nrow")
    return(structure(
      list(),
      names = character(),
      row.names = .row_names_from_ir(rec$row_names, n) %||% .set_row_names(n),
      class = "data.frame"
    ))
  }
  df <- as.data.frame(cols, stringsAsFactors = FALSE, check.names = FALSE)
  rn <- .row_names_from_ir(rec$row_names, nrow(df))
  if (!is.null(rn)) {
    attr(df, "row.names") <- rn
  }
  df
}

# A data record's row names: distinct, non-missing text, one per row.
.row_names_from_ir <- function(rn, n) {
  if (is.null(rn)) {
    return(NULL)
  }
  rn <- unlist(rn, use.names = FALSE)
  # no rows have no names (JSON reads an empty array as an empty list)
  if (identical(n, 0L) && !length(rn)) {
    return(NULL)
  }
  if (!is.character(rn) || length(rn) != n || anyNA(rn) || anyDuplicated(rn)) {
    cli::cli_abort(
      c(
        "Cannot read {.field data$row_names}.",
        "x" = "row names must be distinct text, one for each of the {n} rows."
      ),
      class = "vellumplot_bad_spec"
    )
  }
  rn
}

# A duration column: its numbers and the units recorded beside them, which
# must be units `difftime()` takes (seconds when none are recorded).
.difftime_from_ir <- function(v, units, nm) {
  units <- units %||% "secs"
  if (
    !is.character(units) ||
      length(units) != 1L ||
      !units %in% .DIFFTIME_UNITS
  ) {
    what <- paste0(
      "it must be one of ",
      paste0("\"", .DIFFTIME_UNITS, "\"", collapse = ", "),
      "."
    )
    cli::cli_abort(
      c(
        "Cannot read {.field {paste0('data$value_units$', nm)}}.",
        "x" = "{what}"
      ),
      class = "vellumplot_bad_spec"
    )
  }
  if (!is.numeric(v) && !all(is.na(v))) {
    cli::cli_abort(
      c(
        "Cannot read {.field {paste0('data$values$', nm)}}.",
        "x" = "a duration column must hold numbers."
      ),
      class = "vellumplot_bad_spec"
    )
  }
  as.difftime(as.double(v), units = units)
}

# --- top-level --------------------------------------------------------------

#' Serialize a plot to a plain spec (and back)
#'
#' `as_spec()` turns a [PlotSpec] into a plain, nested, **serializable** R list
#' (data, layers, encodings, scales, coordinates, facets, labels, page size);
#' `from_spec()` rebuilds a `PlotSpec` from that list. Together with
#' [spec_to_json()] / [spec_from_json()] this makes a vellumplot plot a portable
#' *document* — the substrate for the LLM / agent tooling ([spec_fields()],
#' [vplot_from_spec()]) and the Vega-Lite bridge ([spec_to_vegalite()]).
#'
#' @details
#' The spec is a **subset** of the full grammar — the encoding-level state that
#' a portable document can carry faithfully. State that a JSON document cannot
#' represent (custom transform *functions*, gradient paints, a pattern built
#' with [vellum::vl_pattern()] directly, hand-drawn [vl_sketch()] geometry,
#' a secondary axis whose transform is an R function, `sf` CRS objects,
#' a layer's own data too large to write inline) is **refused** with a
#' classed `vellumplot_unserializable` error naming the exact slot — it is
#' never silently dropped. A pattern fill from one of the [patterns] constructors or
#' [pattern_hatch()] (a constant `fill`, or a [scale_pattern()] value) is
#' written as its constructor and arguments, `{".pattern": {"type": "stripe",
#' "angle": 45, ...}}`, and rebuilt from them. A manual palette named by level
#' (`scale_fill_manual(values = c(a = "red", b = "blue"))`) or labels named by
#' break are written as a JSON object, so the names survive. A palette that
#' names only some values writes just those (its unnamed values are unused,
#' as in ggplot2); labels with only some values named, or a name repeated in
#' either, are refused. A secondary axis ([sec_axis()], [dup_axis()]) and
#' the secondary axes' guides (`guides(x.sec = )`) are written when its
#' transform is a formula that uses only `.` (`~ . * 1.8 + 32`), stored as
#' its text, or a scales transform its name rebuilds
#' ([scales::transform_log10()]); a transform given as an R function, or a
#' formula that names another variable, is refused. A stat's function
#' (`mark_summary(fun = median)`, `fun.min`, `fun.max`, `fun.data`,
#' `mark_qq(distribution = )`) is written by its name when it is a function
#' of base R or stats; any other function is refused. Dates, date-times and times of day (`hms`), as data
#' or as a scale's limits and breaks, are written with their class (a time
#' of day as its seconds) and read back as such; a date-time keeps its time
#' zone, the session's too (`tz: ""`). A spec's dates must be whole
#' `YYYY-MM-DD` text and its date-times `YYYY-MM-DD hh:mm:ss` text or epoch
#' milliseconds; anything else is refused. A duration (`difftime`) column
#' is written as its numbers with its units and read back as a duration. A
#' data column of any other class, such as a `units` or `vctrs` vector, or of
#' complex or raw values, is refused. The single exception is theme
#' element customisation, which is styling orthogonal to the data spec: the
#' theme *preset* name, the `base_size` and `base_family` it was built with,
#' and its scalar settings round-trip, but custom `element_*()` overrides are
#' dropped with a warning. A spec holds a `base_size` from 1 to 10,000 points
#' and a `base_family` of at most 200 characters; others are refused, when
#' written as when read.
#'
#' Row names that are names (as `mtcars`' are) are written with the data
#' and read back, so [plot_verify()] accepts the original data for a plot
#' read back from a spec; integer row names are not written.
#'
#' A layer's own data (a layer's `data =`, and the layers [annotate()] and
#' [expand_limits()] add) is written inline on its layer record, as the
#' plot's data is, up to the same size; `from_spec(data = )` replaces only
#' the plot's data, never a layer's. A layer's `data =` given as a function
#' of the plot's data is written as the rows it gave, so it does not follow a
#' replacement plot data. An annotation layer keeps its flag
#' (`annotation: true`), so it still names no axis or legend after the round
#' trip.
#'
#' A layer's per-row interactive arguments (`tooltip =`, `data_id =`,
#' `hover_group =`, `hover_color =`, `selected_color =`, `href =`) are
#' written when each is a column (`{"field": "name"}`) or a constant (`{"value":
#' "text"}`); a tooltip may also be "title: value" lines of columns
#' (`paste0("Name: ", name, "\n", "Age: ", age)`, the form
#' [spec_from_vegalite()] gives a Vega-Lite tooltip of several fields),
#' written as an array of `{"field", "title"}`. Any other expression is code
#' and is refused; a spec read back builds these arguments from column names
#' alone.
#'
#' Channel expressions are stored as text (a column name, or an expression like
#' `log(x)`); the quosure's captured environment is dropped, so an encoding that
#' closes over a local variable will not round-trip.
#'
#' @section Security:
#' A spec carries R code as text: channel expressions (`"log(x)"`), facet
#' variables, formulas (`"y ~ poly(x, 2)"`) and function names in parameters
#' (`fun = "mean"`). A spec from outside the session, such as JSON an LLM agent
#' wrote, could hold any code, so `from_spec()` treats it as untrusted unless
#' `trusted = TRUE`. Before anything is evaluated, each expression is checked
#' against an allowlist. It may use:
#'
#' * data columns, and inside `after_stat()` the stat's variables;
#' * constants, and `pi`, `T`, `F`, `LETTERS`, `letters`, `month.abb`,
#'   `month.name`;
#' * arithmetic, comparison and logical operators, `%in%` and parentheses;
#' * the pure functions `abs()`, `sqrt()`, `exp()`, `expm1()`, `log()`,
#'   `log2()`, `log10()`, `log1p()`, `round()`, `signif()`, `floor()`,
#'   `ceiling()`, `trunc()`, `sign()`, the trigonometric and hyperbolic
#'   functions, `pmin()`, `pmax()`, `min()`, `max()`, `sum()`, `prod()`,
#'   `mean()`, `median()`, `range()`, `sd()`, `var()`, `length()`,
#'   `seq_along()`, `cumsum()`,
#'   `cumprod()`, `cummin()`, `cummax()`, `rank()`, `rev()`, `c()`,
#'   `factor()`, `as.factor()`, `ordered()`, `as.ordered()`, `levels()`,
#'   `as.character()`, `as.numeric()`, `as.double()`, `as.integer()`,
#'   `as.logical()`, `as.Date()`, `interaction()`, `cut()`, `ifelse()`,
#'   `is.na()`, `is.finite()`, `xor()`, `I()`, `paste()`, `paste0()`,
#'   `sprintf()`, `format()`, `nchar()`, `toupper()`, `tolower()`, `substr()`,
#'   `substring()`, `trimws()`, `startsWith()`, `endsWith()` and
#'   [after_stat()];
#' * the `.data` pronoun (`.data$x`, `.data[["x"]]`);
#' * in a formula, which must be written with `~`, also `:`, the variables
#'   `x`, `y` and `.`, and the basis functions `poly()`, `ns()`, `bs()`,
#'   `s()`, `te()` and `ti()`. `splines::ns()`, `splines::bs()`, `mgcv::s()`,
#'   `mgcv::te()` and `mgcv::ti()` may be named in full; the reader drops the
#'   namespace and reads them as `ns()` and so on, so `::` is never
#'   evaluated.
#'
#' Some arguments set how much is computed, so they are capped. The arguments
#' of `cut()`, `format()` and the basis functions after the first must be
#' literal values (a data column could hold any number), a single number at
#' most 10,000 and a `c()` of values at most 10,000 long; only `s()`, `te()`
#' and `ti()` take further covariates by name. `interaction()` combines at
#' most four variables. In a layer's settings, `n` and `bins` may be at most
#' 100,000, `k` and `breaks` (a count, or as many values) at most 10,000, and
#' every number in `method.args`, `fun.args`, `args` and `params` at most
#' 10,000 in size. These caps stop a spec from asking for a billion of
#' something; they are not a time limit, which [mcp_serve()] adds for its
#' own tool calls and a direct caller of [spec_from_json()] does not get.
#'
#' Anything else is refused: braces, assignment, `function`, `::` and `:::`
#' (outside the five basis functions above), `$` and `@` on anything but
#' `.data`, and every other call, including `get()`, `eval()`, `do.call()`,
#' `system()`, file and `Sys.*()` functions.
#'
#' Parameters are checked too:
#'
#' * a layer, channel, condition and facet may hold only the keys
#'   [as_spec()] writes, and a layer's `params` and `stat_params` only
#'   settings some mark or stat takes. An unknown key is refused, because a
#'   reader that looks up `fun` would otherwise find a key named `funX`;
#' * a layer's `interactivity` may hold only the per-row arguments, each a
#'   column or a constant (a tooltip also an array of `{"field", "title"}`);
#' * a `field`, in a channel or in `interactivity`, must be a column of the
#'   data, unless the channel is `after_stat`; it may not be empty, a name R
#'   reads as dots (`...`, `..1`) or a pronoun (`.data`, `.env`). An
#'   `after_stat` field the layer's stat does not compute is reported, with
#'   the variables it does, when the plot is built;
#' * a layer's `stat` must be one vellumplot has, and a facet variable must
#'   not be empty (refused for a trusted spec too);
#' * inline dates and date-times must be whole `YYYY-MM-DD` and
#'   `YYYY-MM-DD hh:mm:ss` text, times of day numbers of seconds, and a
#'   column's time zone must be one of [OlsonNames()] (or `""`, the session's
#'   zone);
#' * a function named as text (`fun`, `fun.min`, `fun.max`, `fun.data`,
#'   `distribution`, and `mark_signif()`'s `method`) must be one string: one
#'   of the functions above, `"mad"`, `"IQR"`, `"quantile"`, a summary
#'   (`"mean_se"`, `"mean_cl_normal"`, `"mean_sdl"`, `"median_hilow"`), a
#'   d/p/q distribution function (`"qnorm"`, `"dexp"`, ...) or a test
#'   (`"t.test"`, `"wilcox.test"`, `"var.test"`, `"ks.test"`,
#'   `"kruskal.test"`);
#' * the arguments passed on in `method.args`, `fun.args`, `args` and
#'   `params` may be numbers and logicals, and text only for these arguments: `family`
#'   (`"gaussian"`, `"binomial"`, `"poisson"`, `"Gamma"`,
#'   `"inverse.gaussian"`, `"quasi"`, `"quasibinomial"`, `"quasipoisson"`,
#'   and loess's `"symmetric"`), `na.action` (`"na.omit"`, `"na.exclude"`,
#'   `"na.fail"`, `"na.pass"`), `method` (mgcv's `"REML"`, `"ML"`,
#'   `"GCV.Cp"`, `"P-REML"`, `"P-ML"`, `"fREML"`, and quantreg's `"br"`,
#'   `"fn"`, `"pfn"`, `"sfn"`, `"fnc"`, `"conquer"`, `"ppro"`, `"lasso"`),
#'   `surface` (`"interpolate"`, `"direct"`) and `statistics`
#'   (`"approximate"`, `"exact"`, `"none"`). Any other text value is refused;
#' * a `formula` must be text or a `{".formula": "..."}` record, never another
#'   object.
#'
#' The refusal is a `vellumplot_unsafe_spec` error naming the field and the
#' offending piece; [spec_diagnose()] reports it as a diagnostic. An
#' expression that passes is evaluated in a sandbox holding only the allowed
#' functions, never in the global environment, and a formula in a child of it
#' that adds the basis functions.
#'
#' A spec built in R ([vplot()] and the `mark_*()` functions) is code you ran
#' yourself and is not checked. To read a spec you wrote that uses other
#' functions, pass `trusted = TRUE`.
#'
#' Data is **inlined** when small (at most a few thousand cells and all-atomic
#' columns) and otherwise stored **by reference** (name + content hash + column
#' schema); a by-reference spec needs `from_spec(spec, data = )` to recompile.
#'
#' @param plot A [PlotSpec].
#' @param spec A spec list from `as_spec()`.
#' @param data Optional data frame to render the spec against. Required when the
#'   spec stores its data by reference; for a spec that inlines its data (or has
#'   no data block), a supplied `data` takes precedence over the inlined copy.
#' @param env The environment channel expressions are re-quoted in (default the
#'   global environment). Used only when `trusted = TRUE`; an untrusted spec is
#'   evaluated in a sandbox that holds just the allowed functions.
#' @param trusted Whether the spec is trusted code. The default, `FALSE`,
#'   checks every expression, formula and function name in the spec against
#'   an allowlist before anything is evaluated, and refuses the spec with a
#'   `vellumplot_unsafe_spec` error otherwise (see the Security section).
#'   Set `TRUE` only for a spec you wrote yourself or read from a source you
#'   trust: its expressions then run as ordinary R code in `env`, with every
#'   function available.
#' @return `as_spec()` returns a named list; `from_spec()` returns a [PlotSpec].
#' @seealso [spec_to_json()], [spec_to_vegalite()], [vplot_from_spec()]
#' @examples
#' p <- vplot(mtcars) |> mark_point(x = wt, y = mpg, color = cyl)
#' spec <- as_spec(p)
#' spec$layers[[1]]$mark
#' p2 <- from_spec(spec)
#' @export
as_spec <- function(plot) {
  .spec_enter()
  plot <- .free_plot(plot)
  if (!S7::S7_inherits(plot, PlotSpec)) {
    cli::cli_abort(
      "{.arg plot} must be a {.cls PlotSpec}, not {.obj_type_friendly {plot}}.",
      call = .spec_state$call
    )
  }
  # A non-column single-value symbol is a setting: serialize its value,
  # which survives the round trip, not a name bound only in this session.
  plot <- .settle_constants(plot)
  if (!is.null(plot@edge_data)) {
    .unserializable(
      "edge_data",
      "graph specs (vgraph) are not serializable yet."
    )
  }
  if (!is.null(plot@clip)) {
    .unserializable(
      "clip",
      "a plot-level clip/mask geometry is not serializable."
    )
  }
  # Declarative interactivity and animation carry tidy-eval quosures (a selection's
  # projection, a transition's state column, a bind's domain) that cannot be
  # serialized. Refuse them explicitly -- like `edge_data`/`clip` and the
  # layer-level `interactivity` slot -- rather than silently dropping them and
  # leaving a `condition()` encoding pointing at a selection that no longer exists.
  if (length(plot@selections) || length(plot@filters) || length(plot@binds)) {
    .unserializable(
      "interactivity",
      "declarative interactivity (select_*/filter_by/bind_scale) is not serializable yet."
    )
  }
  if (!is.null(plot@transition)) {
    .unserializable(
      "transition",
      "a keyframe animation (transition_*) is not serializable yet."
    )
  }
  if (!is.null(plot@source)) {
    .unserializable(
      "source",
      "an inspect_source() provenance binding is not serializable yet."
    )
  }
  out <- list(
    `$schema` = "https://r-vellum.github.io/vellumplot/spec.json",
    version = .SPEC_VERSION,
    width = plot@width,
    height = plot@height,
    dpi = plot@dpi
  )
  out$data <- .data_to_ir(plot@data, where = "data")
  out$layers <- lapply(seq_along(plot@layers), function(i) {
    L <- plot@layers[[i]]
    rec <- .layer_to_ir(L)
    if (!is.null(L@data)) {
      rec$data <- .layer_data_to_ir(L@data, i)
    }
    rec
  })
  # a donut is implied by its pie marker and its coordinate's hole, as the
  # reader takes it (`from_spec()`)
  holed <- !is.null(plot@coord) && isTRUE(plot@coord@rmin > 0)
  for (i in seq_along(out$layers)) {
    if (holed && identical(out$layers[[i]][["function"]], "mark_donut")) {
      out$layers[[i]][["function"]] <- NULL
    }
  }
  if (length(plot@scales)) {
    out$scales <- lapply(plot@scales, .scale_to_ir)
  }
  if (!is.null(plot@coord)) {
    out$coord <- .coord_to_ir(plot@coord)
  }
  if (!is.null(plot@facet)) {
    out$facet <- .facet_to_ir(plot@facet)
  }
  if (length(plot@resolve)) {
    out$resolve <- plot@resolve
  }
  if (length(plot@labels)) {
    labs <- plot@labels
    plain <- vapply(labs, is.character, logical(1))
    if (!all(plain)) {
      .unserializable("labels", .RICH_LABEL_HINT)
    }
    out$labels <- labs
  }
  if (!is.null(plot@marginal)) {
    m <- plot@marginal
    out$marginal <- stats::setNames(
      lapply(.MARGINAL_FIELDS, function(f) S7::prop(m, f)),
      .MARGINAL_FIELDS
    )
  }
  pth <- plot@theme
  th <- .theme_to_ir(pth)
  if (.is_theme_tweak(pth)) {
    # deferred theme() tweaks: the elements they set are dropped;
    # judge them against the gray default, as when theme() merged at once
    pth <- .theme_replay(.preset_theme("gray"), pth)
  }
  if (!is.null(th)) {
    out$theme <- th
    # Warn only on element slots that actually DIFFER from the pristine preset:
    # a bare preset (e.g. `theme_minimal()`) sets many element slots that rebuild
    # from the preset name and must not warn, but a genuine
    # `theme(axis.text = element_text(...))` override on top of a preset does not
    # round-trip and should. Warning only when `vp_preset` is NULL would
    # suppress exactly that case, because a preset keeps its `vp_preset`
    # attribute through `theme()`.
    # The default palettes are compared too: a preset's own (cyberpunk's neon)
    # rebuilds from the name, but a brand or user palette is dropped.
    elems <- setdiff(names(pth %||% list()), .theme_setting_names)
    if (length(elems)) {
      pristine <- .preset_theme(
        attr(pth, "vp_preset") %||% "gray",
        attr(pth, "vp_preset_args")
      )
      dropped <- Filter(
        function(nm) !identical(pth[[nm]], pristine[[nm]]),
        elems
      )
      if (length(dropped)) {
        brand <- attr(pth, "vp_brand")
        cli::cli_warn(c(
          "Dropped custom theme elements ({.field {unlist(dropped)}}) \u2014 theme styling does not round-trip; the preset name is kept.",
          i = if (!is.null(brand)) {
            "The {.fn theme_brand} theme (from {.file {brand}}) is not kept; apply it again after reading the spec."
          }
        ))
      }
    }
  }
  out
}

# A nudge given one per row lives in a hidden column of the spec's data
# (`.tie_row_nudges()`, `.tie_position_nudges()`). Data given to
# `from_spec(data = )` lacks it, and the layer would then draw unshifted
# without a word, so each nudge whose column is gone is named.
.warn_missing_nudge_columns <- function(p) {
  for (i in seq_along(p@layers)) {
    L <- p@layers[[i]]
    rows <- if (is.data.frame(L@data)) L@data else p@data
    cols <- unlist(c(
      L@params[c("nudge_x_col", "nudge_y_col")],
      L@stat_params[c("nudge_x_col", "nudge_y_col")]
    ))
    missing <- cols[is.character(cols) & !cols %in% names(rows)]
    if (length(missing)) {
      cli::cli_warn(c(
        "Layer {i} loses its per-row nudge{?s}: the data has no column {.field {missing}}.",
        i = "A nudge given one per row is stored in the spec's own data; give it again with the new data."
      ))
    }
  }
  invisible()
}

#' @rdname as_spec
#' @export
from_spec <- function(spec, data = NULL, env = globalenv(), trusted = FALSE) {
  if (!is.list(spec)) {
    cli::cli_abort("{.arg spec} must be a spec list from {.fn as_spec}.")
  }
  if (!rlang::is_bool(trusted)) {
    cli::cli_abort("{.arg trusted} must be {.code TRUE} or {.code FALSE}.")
  }
  v <- spec[["version"]] %||% .SPEC_VERSION
  if (!identical(as.character(v), .SPEC_VERSION)) {
    cli::cli_warn(
      "Spec version {.val {v}} differs from this package's {.val {.SPEC_VERSION}}; reading best-effort."
    )
  }
  df <- .data_from_ir(spec[["data"]], data, trusted)
  # A spec that maps data fields but carries (and was given) no data would fail
  # deep in compile with an opaque error. Name the missing references instead.
  if (is.null(df)) {
    refs <- tryCatch(.spec_referenced_fields(spec), error = function(e) {
      character()
    })
    if (length(refs)) {
      cli::cli_abort(
        c(
          "This spec references data field{?s} {.val {refs}} but has no data.",
          "i" = "Supply the data frame: {.code from_spec(spec, data = your_df)}."
        ),
        class = "vellumplot_missing_data"
      )
    }
  }
  # Every piece that becomes code is checked before any of it is parsed into
  # a quosure, and what passes is evaluated among the allowed functions only.
  if (!trusted) {
    .check_spec_safety(
      spec,
      columns = names(df),
      rows = if (!is.null(df)) nrow(df)
    )
    env <- .spec_sandbox()
  }
  p <- PlotSpec(
    data = df,
    width = as.double(spec[["width"]] %||% 6),
    height = as.double(spec[["height"]] %||% 4),
    dpi = as.double(spec[["dpi"]] %||% 96)
  )
  layers <- spec[["layers"]] %||% list()
  p@layers <- lapply(seq_along(layers), function(i) {
    .layer_from_ir(layers[[i]], env, trusted, i)
  })
  .warn_missing_nudge_columns(p)
  scales <- spec[["scales"]] %||% list()
  p@scales <- lapply(seq_along(scales), function(i) {
    .scale_from_ir(scales[[i]], i, trusted)
  })
  if (!is.null(spec[["coord"]])) {
    p@coord <- .coord_from_ir(spec[["coord"]], trusted)
  }
  # a pie read without its constructor (a Vega-Lite arc) is a donut when its
  # polar coordinate has a hole, as `mark_donut()` gives it
  for (i in seq_along(p@layers)) {
    if (
      is.null(layers[[i]][["function"]]) &&
        identical(p@layers[[i]]@constructor, "mark_pie") &&
        isTRUE(p@coord@rmin > 0)
    ) {
      p@layers[[i]]@constructor <- "mark_donut"
    }
  }
  if (!is.null(spec[["facet"]])) {
    p@facet <- .facet_from_ir(
      spec[["facet"]],
      env = env,
      columns = names(df),
      trusted = trusted
    )
  }
  if (length(spec[["resolve"]])) {
    p@resolve <- spec[["resolve"]]
  }
  if (length(spec[["labels"]])) {
    p@labels <- spec[["labels"]]
  }
  if (!is.null(spec[["marginal"]])) {
    m <- spec[["marginal"]]
    args <- m[intersect(names(m), .MARGINAL_FIELDS)]
    # JSON widens these; restore the types MarginalSpec's props expect. Absent
    # fields are left out so the constructor supplies its own defaults.
    if (!is.null(args$size)) {
      args$size <- as.double(args$size)
    }
    if (!is.null(args$adjust)) {
      args$adjust <- as.double(args$adjust)
    }
    if (!is.null(args$bins)) {
      args$bins <- as.integer(args$bins)
    }
    if (!is.null(args$group)) {
      args$group <- isTRUE(args$group)
    }
    p@marginal <- do.call(MarginalSpec, args)
  }
  if (!is.null(spec[["theme"]])) {
    p@theme <- .theme_from_ir(spec[["theme"]], trusted = trusted)
  }
  if (!trusted) {
    p <- .mark_untrusted(p)
  }
  p
}
