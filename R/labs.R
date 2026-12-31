#' @include classes.R
NULL

#' Set plot titles and axis/legend labels
#'
#' Add plot-level text — a `title`, `subtitle`, `caption`, and `tag` — and
#' override the titles of individual axes and legends (`x`, `y`, `color`,
#' `fill`, `size`).
#' The title, subtitle, and tag are drawn in a band above the panels; the caption
#' in a band below. Repeated `labs()` calls merge, with later values winning.
#'
#' Axis/legend overrides set here are used unless a matching `scale_*(name = )`
#' is also given, which takes precedence. With neither, the title is derived from
#' the mapping.
#'
#' @param plot A [PlotSpec].
#' @param title,subtitle,caption,tag Plot-level text. `NULL` leaves it out,
#'   with no room kept for it, as in ggplot2, and passed explicitly removes
#'   one set before; an empty string `""` keeps no room either.
#'   In an animation, the title, subtitle and caption may embed frame variables
#'   such as `"{closest_state}"` or `"{round(frame_time)}"` (see *Frame
#'   variables* in [animate()]).
#' @param x,y,size Axis / legend title overrides for those aesthetics. An
#'   axis title passed as `NULL` or `""` is left out with no room kept for it,
#'   as `theme(axis.title.x = element_blank())` keeps none.
#' @param color,colour Colour-scale title override; `colour` is an alias for
#'   `color`.
#' @param fill Fill-scale title override. `color` and `fill` are separate
#'   scales, so each takes its own title; give both the same title (and map the
#'   same variable) to draw them as one legend.
#' @param alt A text alternative (alt text) describing the plot for screen
#'   readers and other assistive technology. Overrides the description vellumplot
#'   generates automatically; see [plot_alt()]. Emitted into the accessible SVG
#'   (`<desc>`) and tagged PDF (Figure `Alt`) by [render_plot()].
#' @param ... Reserved; passing anything here is an error.
#' @details
#' Any label may be rich text: [vl_md()] for Markdown, [vl_tex()] for LaTeX math, or
#' [vl_plotmath()] for base R plotmath. A plotmath `expression()` (or a quoted
#' call) is typeset through [vl_plotmath()] for you, so
#' `labs(x = expression(alpha^2))` draws \eqn{\alpha^2}, as in ggplot2.
#' @return The modified [PlotSpec].
#' @examples
#' vplot(mtcars) |>
#'   mark_point(x = wt, y = mpg) |>
#'   labs(title = "Fuel economy", x = "Weight", y = "MPG")
#' @export
labs <- function(
  plot,
  title = NULL,
  subtitle = NULL,
  caption = NULL,
  tag = NULL,
  x = NULL,
  y = NULL,
  color = NULL,
  colour = NULL,
  fill = NULL,
  size = NULL,
  alt = NULL,
  ...
) {
  .check_plot(plot)
  rlang::check_dots_empty()
  # Which arguments were actually supplied (even as NULL). An *explicit* NULL means
  # "blank this label" (ggplot2 parity: `labs(x = NULL)` drops the axis title),
  # which is distinct from not passing the argument at all -- so a bare default of
  # NULL cannot carry that intent and we consult the call.
  passed <- names(match.call())[-1L]
  color <- color %||% colour
  color_passed <- any(c("color", "colour") %in% passed)
  candidates <- list(
    title = title,
    subtitle = subtitle,
    caption = caption,
    tag = tag,
    x = x,
    y = y,
    color = color,
    fill = fill,
    size = size,
    alt = alt
  )
  supplied <- c(intersect(names(candidates), passed), if (color_passed) "color")
  over <- candidates[unique(supplied)]
  # An explicitly-passed NULL blanks the label ("" also blanks it downstream).
  # The title, subtitle, caption and tag have no default to blank: NULL
  # removes them (`modifyList()` drops a NULL entry), so no band is kept.
  env <- environment()
  bands <- c("title", "subtitle", "caption", "tag")
  over <- Map(
    function(v, nm) {
      if (!is.null(v)) {
        .labs_value(v, nm, call = env)
      } else if (!nm %in% bands) {
        ""
      }
    },
    over,
    names(over)
  )
  plot@labels <- utils::modifyList(plot@labels, over)
  plot
}

# A base-R plotmath expression (`expression(alpha^2)`, or a quoted call such as
# `quote(alpha^2)`) is typeset through [vl_plotmath()], as ggplot2 users expect,
# not deparsed and drawn as its source text. The label's
# plain text -- what the alt text, the SVG <title>/<desc> and other text-only
# outputs read -- is a readable rendering of the expression
# (`.plotmath_plain()`), not the TeX it is typeset from. `alt` is plain text
# itself, so it takes no expression. Only the first element of an expression
# is drawn, as in ggplot2; more is a warning.
.labs_value <- function(v, name, call = rlang::caller_env()) {
  if (identical(name, "alt") && (is.language(v) || is.expression(v))) {
    cli::cli_abort(
      c(
        "{.arg alt} must be plain text, not an expression.",
        i = "Alt text is read by screen readers; write it out in words."
      ),
      call = call
    )
  }
  .math_label(v, name, fn = "labs", call = call)
}

# A title given as a plotmath `expression()` or quoted call, typeset through
# [vl_plotmath()] with a plain-text reading (`.plotmath_plain()`) for text-only
# outputs; any other value is returned as it is. Shared by `labs()`, the scale
# names (`.add_scale()`), the guide titles (`guide_*(title = )`, through
# `.set_guide()` and a scale's `guide`) and `sec_axis(name = )`, so a title
# reads the same wherever it is set. Only the first element of
# an expression is drawn, as in ggplot2; more is a warning naming `fn` and
# the argument `what`. A string vector with nothing to draw (`character(0)`,
# `c(a = "")`, `c("", "")`) becomes `""`, so every later test for an empty
# title sees one form; `NA` keeps its title track, as in ggplot2.
.math_label <- function(v, what, fn = NULL, call = rlang::caller_env()) {
  if (is.character(v) && !any(nzchar(v))) {
    return("")
  }
  if (is.language(v) && !is.expression(v)) {
    v <- as.expression(list(v))
  }
  if (!is.expression(v)) {
    return(v)
  }
  if (length(v) > 1L) {
    if (is.null(fn)) {
      cli::cli_warn(
        "Only the first element of the expression for {.arg {what}} is used.",
        call = call
      )
    } else {
      cli::cli_warn(
        "{.fn {fn}} uses only the first element of the expression for {.arg {what}}.",
        call = call
      )
    }
  }
  v <- v[1]
  out <- vellum::vl_plotmath(v)
  out@text <- .plotmath_plain(v[[1]])
  out
}

# Scale labels given as plotmath, one per break: an `expression()` (what
# `scales::label_math()` and `parse()` return) or a list of quoted calls. Each
# element is typeset through [vl_plotmath()] (`^`, `[]`, `*`, `%*%`, Greek letters,
# `paste()`, ...) with its plain-text reading for text-only outputs; one that
# vl_plotmath() cannot typeset falls back to its deparsed text, and a number or
# string stays plain text. Returns a list of labels.
.expression_labels <- function(x) {
  lapply(seq_along(x), function(i) {
    e <- x[[i]]
    if (is.null(e) || (is.atomic(e) && !is.language(e))) {
      return(paste(as.character(e), collapse = ""))
    }
    tryCatch(
      {
        out <- vellum::vl_plotmath(as.expression(list(e)))
        out@text <- .plotmath_plain(e)
        out
      },
      error = function(cnd) paste(deparse(e), collapse = "")
    )
  })
}

# A list holding at least one quoted call or symbol (and no rich label): a
# label list to typeset as plotmath.
.is_language_list <- function(x) {
  is.list(x) &&
    !is.data.frame(x) &&
    any(vapply(x, is.language, logical(1))) &&
    !any(vapply(x, .is_rich, logical(1)))
}

# A guide spec (`guide_legend()`, `guide_axis()`, ...) with its `title` read
# through `.math_label()`; any other guide (`"none"`, NULL) as it is.
.guide_math_title <- function(guide, call = rlang::caller_env()) {
  if (is.list(guide) && !is.null(guide$title)) {
    guide$title <- .math_label(guide$title, "title", call = call)
  }
  guide
}

# Greek letter names and their letters, for the plain-text readings of math
# labels (`.plotmath_plain()`, `.tex_plain()`).
.GREEK_PLAIN <- c(
  alpha = "\u03b1",
  beta = "\u03b2",
  gamma = "\u03b3",
  delta = "\u03b4",
  epsilon = "\u03b5",
  zeta = "\u03b6",
  eta = "\u03b7",
  theta = "\u03b8",
  iota = "\u03b9",
  kappa = "\u03ba",
  lambda = "\u03bb",
  mu = "\u03bc",
  nu = "\u03bd",
  xi = "\u03be",
  omicron = "\u03bf",
  pi = "\u03c0",
  rho = "\u03c1",
  sigma = "\u03c3",
  tau = "\u03c4",
  upsilon = "\u03c5",
  phi = "\u03c6",
  chi = "\u03c7",
  psi = "\u03c8",
  omega = "\u03c9",
  Gamma = "\u0393",
  Delta = "\u0394",
  Theta = "\u0398",
  Lambda = "\u039b",
  Xi = "\u039e",
  Pi = "\u03a0",
  Sigma = "\u03a3",
  Phi = "\u03a6",
  Psi = "\u03a8",
  Omega = "\u03a9"
)

# TeX symbol commands beyond the Greek letters, and their Unicode characters.
.TEX_SYMBOLS <- c(
  varepsilon = "\u03b5",
  vartheta = "\u03b8",
  varphi = "\u03c6",
  varpi = "\u03c0",
  varrho = "\u03c1",
  varsigma = "\u03c2",
  times = "\u00d7",
  cdot = "\u00b7",
  pm = "\u00b1",
  mp = "\u2213",
  div = "\u00f7",
  le = "\u2264",
  leq = "\u2264",
  ge = "\u2265",
  geq = "\u2265",
  ne = "\u2260",
  neq = "\u2260",
  approx = "\u2248",
  equiv = "\u2261",
  sim = "~",
  propto = "\u221d",
  infty = "\u221e",
  partial = "\u2202",
  nabla = "\u2207",
  sum = "\u03a3",
  prod = "\u03a0",
  int = "\u222b",
  to = "\u2192",
  rightarrow = "\u2192",
  leftarrow = "\u2190",
  Rightarrow = "\u21d2",
  leftrightarrow = "\u2194",
  "in" = "\u2208",
  notin = "\u2209",
  subset = "\u2282",
  cup = "\u222a",
  cap = "\u2229",
  forall = "\u2200",
  exists = "\u2203",
  ell = "\u2113",
  circ = "\u2218",
  degree = "\u00b0",
  ldots = "\u2026",
  dots = "\u2026",
  cdots = "\u22ef",
  prime = "\u2032",
  hbar = "\u0127",
  star = "*",
  ast = "*",
  lt = "<",
  gt = ">"
)

# Plotmath symbols beyond the Greek letters, and their Unicode characters
# (`.plotmath_plain()`).
.PLOTMATH_SYMBOLS <- c(
  infinity = "\u221e",
  degree = "\u00b0",
  minute = "\u2032",
  second = "\u2033",
  cdots = "\u22ef",
  ldots = "\u2026",
  "..." = "\u2026",
  partialdiff = "\u2202",
  nabla = "\u2207",
  aleph = "\u2135",
  theta1 = "\u03d1",
  phi1 = "\u03d5",
  sigma1 = "\u03c2",
  omega1 = "\u03d6",
  Upsilon1 = "\u03d2",
  Upsilon = "\u03a5",
  epsilon1 = "\u03f5"
)

# Plotmath binary operators and the characters they read as.
.PLOTMATH_OPERATORS <- c(
  "==" = "=",
  "!=" = "\u2260",
  "<=" = "\u2264",
  ">=" = "\u2265",
  "%+-%" = "\u00b1",
  "%/%" = "\u00f7",
  "%*%" = "\u00d7",
  "%.%" = "\u00b7",
  "%~~%" = "\u2248",
  "%=~%" = "\u2245",
  "%==%" = "\u2261",
  "%prop%" = "\u221d",
  "%~%" = "\u223c",
  "%->%" = "\u2192",
  "%<-%" = "\u2190",
  "%<->%" = "\u2194",
  "%=>%" = "\u21d2",
  "%<=%" = "\u21d0",
  "%<=>%" = "\u21d4",
  "%up%" = "\u2191",
  "%down%" = "\u2193",
  "%dblup%" = "\u21d1",
  "%dbldown%" = "\u21d3",
  "%subset%" = "\u2282",
  "%subseteq%" = "\u2286",
  "%supset%" = "\u2283",
  "%supseteq%" = "\u2287",
  "%notsubset%" = "\u2284",
  "%in%" = "\u2208",
  "%notin%" = "\u2209"
)

# Plotmath accents and the combining marks they read as, put after each
# character of the argument (`bar(x)` reads "x\u0304").
.PLOTMATH_ACCENTS <- c(
  hat = "\u0302",
  widehat = "\u0302",
  tilde = "\u0303",
  widetilde = "\u0303",
  bar = "\u0304",
  widebar = "\u0304",
  dot = "\u0307",
  ring = "\u030a",
  underline = "\u0332"
)

# Plotmath functions that only style or space their argument: the reading
# keeps the argument.
.PLOTMATH_STYLES <- c(
  "bold",
  "italic",
  "plain",
  "bolditalic",
  "symbol",
  "displaystyle",
  "textstyle",
  "scriptstyle",
  "scriptscriptstyle"
)

# Superscript forms of the characters a root index is written with. Unicode
# has no superscript q (nor most capitals), so not every index has one.
.SUPERSCRIPT_PLAIN <- c(
  "0" = "\u2070",
  "1" = "\u00b9",
  "2" = "\u00b2",
  "3" = "\u00b3",
  "4" = "\u2074",
  "5" = "\u2075",
  "6" = "\u2076",
  "7" = "\u2077",
  "8" = "\u2078",
  "9" = "\u2079",
  "+" = "\u207a",
  "-" = "\u207b",
  "=" = "\u207c",
  "(" = "\u207d",
  ")" = "\u207e",
  a = "\u1d43",
  b = "\u1d47",
  c = "\u1d9c",
  d = "\u1d48",
  e = "\u1d49",
  f = "\u1da0",
  g = "\u1d4d",
  h = "\u02b0",
  i = "\u2071",
  j = "\u02b2",
  k = "\u1d4f",
  l = "\u02e1",
  m = "\u1d50",
  n = "\u207f",
  o = "\u1d52",
  p = "\u1d56",
  r = "\u02b3",
  s = "\u02e2",
  t = "\u1d57",
  u = "\u1d58",
  v = "\u1d5b",
  w = "\u02b7",
  x = "\u02e3",
  y = "\u02b8",
  z = "\u1dbb"
)

# The radical sign of a root with index `index` (plain text): the cube and
# fourth roots have their own signs, any other index sits before the square
# root sign as a superscript ("\u207f\u221a" for an n-th root), or in
# parentheses when it has no superscript form.
.root_plain <- function(index) {
  index <- gsub("\\s+", "", index)
  own <- c("2" = "\u221a", "3" = "\u221b", "4" = "\u221c")
  if (index %in% names(own)) {
    return(own[[index]])
  }
  ch <- strsplit(index, "", fixed = TRUE)[[1]]
  if (length(ch) && all(ch %in% names(.SUPERSCRIPT_PLAIN))) {
    return(paste0(paste(.SUPERSCRIPT_PLAIN[ch], collapse = ""), "\u221a"))
  }
  paste0("(", index, ")\u221a")
}

# A plain-text reading of a plotmath expression, for text-only outputs (alt
# text, tooltips, widget payloads): Greek letter names and symbols
# (`infinity`, `degree`, ...) become their Unicode characters, `paste()` / `*`
# join their parts, `~` is a space, `list()` separates with commas, a
# superscript keeps `^`, a subscript becomes `_`, an operator reads as its
# sign (`%+-%` as a plus-minus sign, `<=` as a less-than-or-equal sign),
# `sqrt(x)` reads "\u221ax" and `sqrt(x, n)` "\u207f\u221ax", `frac(a + b, c)`
# reads "(a + b)/c", braces group without showing, an accent (`hat()`,
# `bar()`, ...) becomes a combining mark on its argument, styling functions
# (`bold()`, `italic()`, ...) keep their argument, and any other function
# keeps its name, as `f(x)`. `alpha^2` reads "\u03b1^2", `beta[i]` "\u03b2_i",
# `hat(beta)` "\u03b2\u0302", `degree*C` "\u00b0C".
.plotmath_plain <- function(e) {
  sym <- c(.GREEK_PLAIN, .PLOTMATH_SYMBOLS)
  # parentheses around a multi-character operand of a root
  # (combining accent marks do not count)
  wrap <- function(a) {
    if (nchar(gsub("[\u0300-\u036f]", "", a)) > 1L) paste0("(", a, ")") else a
  }
  # An accent marks the letters and digits of its argument; on a script
  # (`hat(beta[1])`, `tilde(x^2)`) only the base, as plotmath draws it
  # ("\u03b2\u0302_1", "x\u0303^2").
  accent <- function(e, mark) {
    if (is.call(e) && length(e) == 3L) {
      op <- as.character(e[[1]])[1]
      if (op %in% c("[", "^")) {
        sep <- if (op == "[") "_" else "^"
        return(paste0(accent(e[[2]], mark), sep, walk(e[[3]])))
      }
    }
    ch <- strsplit(walk(e), "", fixed = TRUE)[[1]]
    mk <- grepl("^[\\p{L}\\p{N}]$", ch, perl = TRUE)
    paste0(ch, ifelse(mk, mark, ""), collapse = "")
  }
  is_frac <- function(x) {
    is.call(x) && as.character(x[[1]])[1] %in% c("frac", "over")
  }
  walk <- function(e) {
    if (is.symbol(e)) {
      nm <- as.character(e)
      return(if (nm %in% names(sym)) sym[[nm]] else nm)
    }
    if (!is.call(e)) {
      return(paste(as.character(e), collapse = ""))
    }
    fn <- as.character(e[[1]])[1]
    args <- lapply(as.list(e)[-1], walk)
    n <- length(args)
    if (fn %in% c("paste", "*")) {
      # a space either side of a fraction keeps its neighbours out of it:
      # `frac(1, 2) * x` reads "1/2 x", not "1/2x"
      parts <- unlist(args)
      fr <- vapply(as.list(e)[-1], is_frac, NA)
      sep <- (fr[-n] | fr[-1]) & nzchar(parts[-n]) & nzchar(parts[-1])
      gap <- c(ifelse(sep, " ", ""), "")
      return(paste0(parts, gap, collapse = ""))
    }
    if (identical(fn, "list")) {
      return(paste(unlist(args), collapse = ", "))
    }
    # `~` is a space; `a ~~ b` (a unary `~` inside a binary one) reads "a b"
    if (identical(fn, "~")) {
      return(trimws(paste(unlist(args), collapse = " ")))
    }
    # a script grouped in braces (`x^{a + b}`) is parenthesised when longer
    # than one character, as the TeX reading does
    if (fn %in% c("^", "[") && n == 2L) {
      script <- args[[2]]
      if (is.call(e[[3]]) && identical(e[[3]][[1]], as.name("{"))) {
        script <- wrap(script)
      }
      # a fraction as the base is parenthesised: "((a + b)/c)^2"
      base <- if (is_frac(e[[2]])) paste0("(", args[[1]], ")") else args[[1]]
      return(paste0(base, if (fn == "^") "^" else "_", script))
    }
    if (identical(fn, "(") && n == 1L) {
      return(paste0("(", args[[1]], ")"))
    }
    # braces group invisibly
    if (identical(fn, "{")) {
      return(paste0(unlist(args), collapse = ""))
    }
    # a numerator or denominator longer than one character is parenthesised,
    # so `frac(a + b, c)` reads "(a + b)/c", not "a + b/c"; a plain number or
    # an operand already in parentheses is not
    if (fn %in% c("frac", "over") && n == 2L) {
      part <- function(i) {
        a <- args[[i]]
        if (
          grepl("^-?[0-9.]+$", a) ||
            (is.call(e[[i + 1L]]) && identical(e[[i + 1L]][[1]], as.name("(")))
        ) {
          return(a)
        }
        wrap(a)
      }
      return(paste0(part(1L), "/", part(2L)))
    }
    if (identical(fn, "atop") && n == 2L) {
      return(paste(args[[1]], args[[2]]))
    }
    if (identical(fn, "sqrt") && n %in% 1:2) {
      root <- if (n == 1L) "2" else args[[2]]
      return(paste0(.root_plain(root), wrap(args[[1]])))
    }
    if (identical(fn, "abs") && n == 1L) {
      return(paste0("|", args[[1]], "|"))
    }
    if (fn %in% c("group", "bgroup") && n == 3L) {
      return(paste0(args[[1]], args[[2]], args[[3]]))
    }
    if (fn %in% c("sum", "prod", "integral") && n >= 1L) {
      op <- c(sum = "\u03a3", prod = "\u03a0", integral = "\u222b")[[fn]]
      return(paste0(op, " ", args[[1]]))
    }
    if (fn %in% c("phantom", "vphantom")) {
      return("")
    }
    if (fn %in% names(.PLOTMATH_ACCENTS) && n == 1L) {
      return(accent(e[[2]], .PLOTMATH_ACCENTS[[fn]]))
    }
    if (fn %in% .PLOTMATH_STYLES && n == 1L) {
      return(args[[1]])
    }
    # a times sign joins its operands, as in "3\u00d710^4"
    if (identical(fn, "%*%") && n == 2L) {
      return(paste0(args[[1]], "\u00d7", args[[2]]))
    }
    if (fn %in% names(.PLOTMATH_OPERATORS) && n == 2L) {
      return(paste(args[[1]], .PLOTMATH_OPERATORS[[fn]], args[[2]]))
    }
    if (n == 2L && grepl("^[^A-Za-z.]", fn)) {
      return(paste(args[[1]], fn, args[[2]]))
    }
    if (n == 1L && grepl("^[^A-Za-z.]", fn)) {
      return(paste0(fn, args[[1]]))
    }
    # any other function keeps its name: `f(x)`, `log(y)`
    paste0(fn, "(", paste(unlist(args), collapse = ", "), ")")
  }
  walk(e)
}

# A plain-text reading of a TeX formula, for text-only outputs (the alt text,
# the SVG <title>/<desc>), in the style of `.plotmath_plain()`: Greek letters
# and common symbols become their Unicode characters, a superscript keeps `^`
# and a subscript becomes `_` (with parentheses around more than one
# character), `\frac{a}{b}` reads "a/b" and `\sqrt{x}` "\u221a(x)", styling
# and accent commands (`\mathrm{}`, `\hat{}`, ...) keep their argument, and
# spacing commands become a space. `\alpha^{2}` reads "\u03b1^2",
# `\beta_{i}` "\u03b2_i".
.tex_plain <- function(x) {
  if (!is.character(x) || length(x) != 1L || is.na(x)) {
    return(x)
  }
  sym <- c(.GREEK_PLAIN, .TEX_SYMBOLS)
  # A line break `\\` reads as a space. Escaped braces stand aside (restored
  # at the end) so they are not read as a group; other escaped characters are
  # just the character.
  x <- gsub("\\\\", " ", x, fixed = TRUE)
  x <- gsub("\\{", "\u0002", x, fixed = TRUE)
  x <- gsub("\\}", "\u0003", x, fixed = TRUE)
  x <- gsub("\\\\([$%&#_])", "\\1", x, perl = TRUE)
  # Spacing: `\,` `\:` `\;` `\ ` `~` `\quad` read as a space, `\!` as none.
  x <- gsub("\\\\[,:;> ]|~|\\\\q?quad(?![A-Za-z])", " ", x, perl = TRUE)
  x <- gsub("\\!", "", x, fixed = TRUE)
  x <- gsub(
    paste0(
      "\\\\(left|right|[bB]igg?[lr]?|displaystyle|textstyle|scriptstyle|",
      "scriptscriptstyle|limits|nolimits)(?![A-Za-z])"
    ),
    "",
    x,
    perl = TRUE
  )
  # Symbol commands (a whole command name, so `\in` leaves `\int` alone).
  m <- gregexpr("\\\\[A-Za-z]+", x, perl = TRUE)
  regmatches(x, m) <- lapply(regmatches(x, m), function(cmd) {
    nm <- substring(cmd, 2L)
    ifelse(nm %in% names(sym), unname(sym[nm]), cmd)
  })
  wrap <- function(a) if (nchar(a) > 1L) paste0("(", a, ")") else a
  # Innermost brace groups first, until none is left. `\frac` and `\sqrt`
  # read once their arguments are flat, so a nested argument keeps its
  # structure (`\frac{\alpha}{x^{2}}` reads "\u03b1/(x^2)").
  repeat {
    before <- x
    x <- .gsub_fn("\\\\frac\\{([^{}]*)\\}\\{([^{}]*)\\}", x, function(g) {
      paste0(wrap(trimws(g[1])), "/", wrap(trimws(g[2])))
    })
    x <- .gsub_fn("\\\\sqrt\\[([^][{}]*)\\]\\{([^{}]*)\\}", x, function(g) {
      paste0(.root_plain(trimws(g[1])), "(", trimws(g[2]), ")")
    })
    x <- .gsub_fn("\\\\sqrt\\{([^{}]*)\\}", x, function(g) {
      paste0("\u221a(", trimws(g[1]), ")")
    })
    # A script reads as `^`/`_` and its argument, in parentheses when it is
    # longer than one character.
    x <- .gsub_fn("([\\^_])\\{([^{}]*)\\}", x, function(g) {
      paste0(g[1], wrap(trimws(g[2])))
    })
    # A command with a group argument (style, accent, `\text{}`) keeps it;
    # `\frac` and `\sqrt` are read above.
    x <- gsub(
      "\\\\(?!(?:frac|sqrt)(?![A-Za-z]))[A-Za-z]+\\*?\\{([^{}]*)\\}",
      "\\1",
      x,
      perl = TRUE
    )
    # A bare group, not an argument of `\frac` / `\sqrt`.
    x <- gsub("(?<![A-Za-z}\\]])\\{([^{}]*)\\}", "\\1", x, perl = TRUE)
    if (identical(x, before)) {
      break
    }
  }
  # Any command or brace left over reads as its name / drops out.
  x <- gsub("\\\\([A-Za-z]+)", "\\1", x, perl = TRUE)
  x <- gsub("[{}]", "", x)
  x <- chartr("\u0002\u0003", "{}", x)
  trimws(gsub(" {2,}", " ", x))
}

# `gsub()` with a function of the captured groups as the replacement.
.gsub_fn <- function(pattern, x, fn) {
  m <- regexpr(pattern, x, perl = TRUE)
  while (m > 0L) {
    st <- attr(m, "capture.start")
    ln <- attr(m, "capture.length")
    groups <- substring(x, st, st + ln - 1L)
    rep <- fn(groups)
    x <- paste0(
      substr(x, 1L, m - 1L),
      rep,
      substr(x, m + attr(m, "match.length"), nchar(x))
    )
    m <- regexpr(pattern, x, perl = TRUE)
  }
  x
}

# The plain text of a rich label, for text-only outputs: a vl_tex() or vl_plotmath()
# label's formula read by `.tex_plain()` (unless it carries a reading of its
# own, as an expression typeset by `.math_label()` does), an vl_md() label's
# words without the markup, from its parsed runs, with each math run read by
# `.tex_plain()`. Reading the runs, not re-scanning the text, keeps a
# literal or escaped `$` (a price) as text.
.rich_plain <- function(x) {
  if (inherits(x, "vellum::vellum_tex_label")) {
    return(if (identical(x@text, x@tex)) .tex_plain(x@tex) else x@text)
  }
  if (inherits(x, "vellum::vellum_md_label") && length(x@runs)) {
    parts <- vapply(
      x@runs,
      function(r) {
        if (!is.null(r$math)) {
          .tex_plain(r$math)
        } else {
          paste(as.character(r$text %||% ""), collapse = "")
        }
      },
      character(1)
    )
    return(paste(parts, collapse = ""))
  }
  x@text
}
