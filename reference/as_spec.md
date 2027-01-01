# Serialize a plot to a plain spec (and back)

`as_spec()` turns a
[PlotSpec](https://r-vellum.github.io/vellumplot/reference/PlotSpec.md)
into a plain, nested, **serializable** R list (data, layers, encodings,
scales, coordinates, facets, labels, page size); `from_spec()` rebuilds
a `PlotSpec` from that list. Together with
[`spec_to_json()`](https://r-vellum.github.io/vellumplot/reference/spec_to_json.md)
/
[`spec_from_json()`](https://r-vellum.github.io/vellumplot/reference/spec_to_json.md)
this makes a vellumplot plot a portable *document* — the substrate for
the LLM / agent tooling
([`spec_fields()`](https://r-vellum.github.io/vellumplot/reference/spec_fields.md),
[`vplot_from_spec()`](https://r-vellum.github.io/vellumplot/reference/spec_diagnose.md))
and the Vega-Lite bridge
([`spec_to_vegalite()`](https://r-vellum.github.io/vellumplot/reference/spec_to_vegalite.md)).

## Usage

``` r
as_spec(plot)

from_spec(spec, data = NULL, env = globalenv(), trusted = FALSE)
```

## Arguments

- plot:

  A
  [PlotSpec](https://r-vellum.github.io/vellumplot/reference/PlotSpec.md).

- spec:

  A spec list from `as_spec()`.

- data:

  Optional data frame to render the spec against. Required when the spec
  stores its data by reference; for a spec that inlines its data (or has
  no data block), a supplied `data` takes precedence over the inlined
  copy.

- env:

  The environment channel expressions are re-quoted in (default the
  global environment). Used only when `trusted = TRUE`; an untrusted
  spec is evaluated in a sandbox that holds just the allowed functions.

- trusted:

  Whether the spec is trusted code. The default, `FALSE`, checks every
  expression, formula and function name in the spec against an allowlist
  before anything is evaluated, and refuses the spec with a
  `vellumplot_unsafe_spec` error otherwise (see the Security section).
  Set `TRUE` only for a spec you wrote yourself or read from a source
  you trust: its expressions then run as ordinary R code in `env`, with
  every function available.

## Value

`as_spec()` returns a named list; `from_spec()` returns a
[PlotSpec](https://r-vellum.github.io/vellumplot/reference/PlotSpec.md).

## Details

The spec is a **subset** of the full grammar — the encoding-level state
that a portable document can carry faithfully. State that a JSON
document cannot represent (custom transform *functions*, gradient
paints, a pattern built with
[`vellum::vl_pattern()`](https://r-vellum.github.io/vellum/reference/vl_pattern.html)
directly, hand-drawn
[`vl_sketch()`](https://r-vellum.github.io/vellumplot/reference/vl_sketch.md)
geometry, a secondary axis whose transform is an R function, `sf` CRS
objects, a layer's own data too large to write inline) is **refused**
with a classed `vellumplot_unserializable` error naming the exact slot —
it is never silently dropped. A pattern fill from one of the
[patterns](https://r-vellum.github.io/vellumplot/reference/patterns.md)
constructors or
[`pattern_hatch()`](https://r-vellum.github.io/vellumplot/reference/pattern_hatch.md)
(a constant `fill`, or a
[`scale_pattern()`](https://r-vellum.github.io/vellumplot/reference/scale_pattern.md)
value) is written as its constructor and arguments,
`{".pattern": {"type": "stripe", "angle": 45, ...}}`, and rebuilt from
them. A manual palette named by level
(`scale_fill_manual(values = c(a = "red", b = "blue"))`) or labels named
by break are written as a JSON object, so the names survive. A palette
that names only some values writes just those (its unnamed values are
unused, as in ggplot2); labels with only some values named, or a name
repeated in either, are refused. A secondary axis
([`sec_axis()`](https://r-vellum.github.io/vellumplot/reference/sec_axis.md),
[`dup_axis()`](https://r-vellum.github.io/vellumplot/reference/sec_axis.md))
and the secondary axes' guides (`guides(x.sec = )`) are written when its
transform is a formula that uses only `.` (`~ . * 1.8 + 32`), stored as
its text, or a scales transform its name rebuilds
([`scales::transform_log10()`](https://scales.r-lib.org/reference/transform_log.html));
a transform given as an R function, or a formula that names another
variable, is refused. A stat's function (`mark_summary(fun = median)`,
`fun.min`, `fun.max`, `fun.data`, `mark_qq(distribution = )`) is written
by its name when it is a function of base R or stats; any other function
is refused. Dates, date-times and times of day (`hms`), as data or as a
scale's limits and breaks, are written with their class (a time of day
as its seconds) and read back as such; a date-time keeps its time zone,
the session's too (`tz: ""`). A spec's dates must be whole `YYYY-MM-DD`
text and its date-times `YYYY-MM-DD hh:mm:ss` text or epoch
milliseconds; anything else is refused. A duration (`difftime`) column
is written as its numbers with its units and read back as a duration. A
data column of any other class, such as a `units` or `vctrs` vector, or
of complex or raw values, is refused. The single exception is theme
element customisation, which is styling orthogonal to the data spec: the
theme *preset* name, the `base_size` and `base_family` it was built
with, and its scalar settings round-trip, but custom `element_*()`
overrides are dropped with a warning. A spec holds a `base_size` from 1
to 10,000 points and a `base_family` of at most 200 characters; others
are refused, when written as when read.

Row names that are names (as `mtcars`' are) are written with the data
and read back, so
[`plot_verify()`](https://r-vellum.github.io/vellumplot/reference/plot_verify.md)
accepts the original data for a plot read back from a spec; integer row
names are not written.

A layer's own data (a layer's `data =`, and the layers
[`annotate()`](https://r-vellum.github.io/vellumplot/reference/annotate.md)
and
[`expand_limits()`](https://r-vellum.github.io/vellumplot/reference/expand_limits.md)
add) is written inline on its layer record, as the plot's data is, up to
the same size; `from_spec(data = )` replaces only the plot's data, never
a layer's. A layer's `data =` given as a function of the plot's data is
written as the rows it gave, so it does not follow a replacement plot
data. An annotation layer keeps its flag (`annotation: true`), so it
still names no axis or legend after the round trip.

A layer's per-row interactive arguments (`tooltip =`, `data_id =`,
`hover_group =`, `hover_color =`, `selected_color =`, `href =`) are
written when each is a column (`{"field": "name"}`) or a constant
(`{"value": "text"}`); a tooltip may also be "title: value" lines of
columns (`paste0("Name: ", name, "\n", "Age: ", age)`, the form
[`spec_from_vegalite()`](https://r-vellum.github.io/vellumplot/reference/spec_to_vegalite.md)
gives a Vega-Lite tooltip of several fields), written as an array of
`{"field", "title"}`. Any other expression is code and is refused; a
spec read back builds these arguments from column names alone.

Channel expressions are stored as text (a column name, or an expression
like `log(x)`); the quosure's captured environment is dropped, so an
encoding that closes over a local variable will not round-trip.

## Security

A spec carries R code as text: channel expressions (`"log(x)"`), facet
variables, formulas (`"y ~ poly(x, 2)"`) and function names in
parameters (`fun = "mean"`). A spec from outside the session, such as
JSON an LLM agent wrote, could hold any code, so `from_spec()` treats it
as untrusted unless `trusted = TRUE`. Before anything is evaluated, each
expression is checked against an allowlist. It may use:

- data columns, and inside
  [`after_stat()`](https://r-vellum.github.io/vellumplot/reference/after_stat.md)
  the stat's variables;

- constants, and `pi`, `T`, `F`, `LETTERS`, `letters`, `month.abb`,
  `month.name`;

- arithmetic, comparison and logical operators, `%in%` and parentheses;

- the pure functions [`abs()`](https://rdrr.io/r/base/MathFun.html),
  [`sqrt()`](https://rdrr.io/r/base/MathFun.html),
  [`exp()`](https://rdrr.io/r/base/Log.html),
  [`expm1()`](https://rdrr.io/r/base/Log.html),
  [`log()`](https://rdrr.io/r/base/Log.html),
  [`log2()`](https://rdrr.io/r/base/Log.html),
  [`log10()`](https://rdrr.io/r/base/Log.html),
  [`log1p()`](https://rdrr.io/r/base/Log.html),
  [`round()`](https://rdrr.io/r/base/Round.html),
  [`signif()`](https://rdrr.io/r/base/Round.html),
  [`floor()`](https://rdrr.io/r/base/Round.html),
  [`ceiling()`](https://rdrr.io/r/base/Round.html),
  [`trunc()`](https://rdrr.io/r/base/Round.html),
  [`sign()`](https://rdrr.io/r/base/sign.html), the trigonometric and
  hyperbolic functions,
  [`pmin()`](https://rdrr.io/r/base/Extremes.html),
  [`pmax()`](https://rdrr.io/r/base/Extremes.html),
  [`min()`](https://rdrr.io/r/base/Extremes.html),
  [`max()`](https://rdrr.io/r/base/Extremes.html),
  [`sum()`](https://rdrr.io/r/base/sum.html),
  [`prod()`](https://rdrr.io/r/base/prod.html),
  [`mean()`](https://rdrr.io/r/base/mean.html),
  [`median()`](https://rdrr.io/r/stats/median.html),
  [`range()`](https://rdrr.io/r/base/range.html),
  [`sd()`](https://rdrr.io/r/stats/sd.html),
  [`var()`](https://rdrr.io/r/stats/cor.html),
  [`length()`](https://rdrr.io/r/base/length.html),
  [`seq_along()`](https://rdrr.io/r/base/seq.html),
  [`cumsum()`](https://rdrr.io/r/base/cumsum.html),
  [`cumprod()`](https://rdrr.io/r/base/cumsum.html),
  [`cummin()`](https://rdrr.io/r/base/cumsum.html),
  [`cummax()`](https://rdrr.io/r/base/cumsum.html),
  [`rank()`](https://rdrr.io/r/base/rank.html),
  [`rev()`](https://rdrr.io/r/base/rev.html),
  [`c()`](https://rdrr.io/r/base/c.html),
  [`factor()`](https://rdrr.io/r/base/factor.html),
  [`as.factor()`](https://rdrr.io/r/base/factor.html),
  [`ordered()`](https://rdrr.io/r/base/factor.html),
  [`as.ordered()`](https://rdrr.io/r/base/factor.html),
  [`levels()`](https://rdrr.io/r/base/levels.html),
  [`as.character()`](https://rdrr.io/r/base/character.html),
  [`as.numeric()`](https://rdrr.io/r/base/numeric.html),
  [`as.double()`](https://rdrr.io/r/base/double.html),
  [`as.integer()`](https://rdrr.io/r/base/integer.html),
  [`as.logical()`](https://rdrr.io/r/base/logical.html),
  [`as.Date()`](https://rdrr.io/r/base/as.Date.html),
  [`interaction()`](https://rdrr.io/r/base/interaction.html),
  [`cut()`](https://rdrr.io/r/base/cut.html),
  [`ifelse()`](https://rdrr.io/r/base/ifelse.html),
  [`is.na()`](https://rdrr.io/r/base/NA.html),
  [`is.finite()`](https://rdrr.io/r/base/is.finite.html),
  [`xor()`](https://rdrr.io/r/base/Logic.html),
  [`I()`](https://rdrr.io/r/base/AsIs.html),
  [`paste()`](https://rdrr.io/r/base/paste.html),
  [`paste0()`](https://rdrr.io/r/base/paste.html),
  [`sprintf()`](https://rdrr.io/r/base/sprintf.html),
  [`format()`](https://rdrr.io/r/base/format.html),
  [`nchar()`](https://rdrr.io/r/base/nchar.html),
  [`toupper()`](https://rdrr.io/r/base/chartr.html),
  [`tolower()`](https://rdrr.io/r/base/chartr.html),
  [`substr()`](https://rdrr.io/r/base/substr.html),
  [`substring()`](https://rdrr.io/r/base/substr.html),
  [`trimws()`](https://rdrr.io/r/base/trimws.html),
  [`startsWith()`](https://rdrr.io/r/base/startsWith.html),
  [`endsWith()`](https://rdrr.io/r/base/startsWith.html) and
  [`after_stat()`](https://r-vellum.github.io/vellumplot/reference/after_stat.md);

- the `.data` pronoun (`.data$x`, `.data[["x"]]`);

- in a formula, which must be written with `~`, also `:`, the variables
  `x`, `y` and `.`, and the basis functions
  [`poly()`](https://rdrr.io/r/stats/poly.html), `ns()`, `bs()`, `s()`,
  `te()` and `ti()`.
  [`splines::ns()`](https://rdrr.io/r/splines/ns.html),
  [`splines::bs()`](https://rdrr.io/r/splines/bs.html),
  [`mgcv::s()`](https://rdrr.io/pkg/mgcv/man/s.html),
  [`mgcv::te()`](https://rdrr.io/pkg/mgcv/man/te.html) and
  [`mgcv::ti()`](https://rdrr.io/pkg/mgcv/man/te.html) may be named in
  full; the reader drops the namespace and reads them as `ns()` and so
  on, so `::` is never evaluated.

Some arguments set how much is computed, so they are capped. The
arguments of [`cut()`](https://rdrr.io/r/base/cut.html),
[`format()`](https://rdrr.io/r/base/format.html) and the basis functions
after the first must be literal values (a data column could hold any
number), a single number at most 10,000 and a
[`c()`](https://rdrr.io/r/base/c.html) of values at most 10,000 long;
only `s()`, `te()` and `ti()` take further covariates by name.
[`interaction()`](https://rdrr.io/r/base/interaction.html) combines at
most four variables. In a layer's settings, `n` and `bins` may be at
most 100,000, `k` and `breaks` (a count, or as many values) at most
10,000, and every number in `method.args`, `fun.args`, `args` and
`params` at most 10,000 in size. These caps stop a spec from asking for
a billion of something; they are not a time limit, which
[`mcp_serve()`](https://r-vellum.github.io/vellumplot/reference/mcp_serve.md)
adds for its own tool calls and a direct caller of
[`spec_from_json()`](https://r-vellum.github.io/vellumplot/reference/spec_to_json.md)
does not get.

Anything else is refused: braces, assignment, `function`, `::` and `:::`
(outside the five basis functions above), `$` and `@` on anything but
`.data`, and every other call, including
[`get()`](https://rdrr.io/r/base/get.html),
[`eval()`](https://rdrr.io/r/base/eval.html),
[`do.call()`](https://rdrr.io/r/base/do.call.html),
[`system()`](https://rdrr.io/r/base/system.html), file and `Sys.*()`
functions.

Parameters are checked too:

- a layer, channel, condition and facet may hold only the keys
  `as_spec()` writes, and a layer's `params` and `stat_params` only
  settings some mark or stat takes. An unknown key is refused, because a
  reader that looks up `fun` would otherwise find a key named `funX`;

- a layer's `interactivity` may hold only the per-row arguments, each a
  column or a constant (a tooltip also an array of
  `{"field", "title"}`);

- a `field`, in a channel or in `interactivity`, must be a column of the
  data, unless the channel is `after_stat`; it may not be empty, a name
  R reads as dots (`...`, `..1`) or a pronoun (`.data`, `.env`). An
  `after_stat` field the layer's stat does not compute is reported, with
  the variables it does, when the plot is built;

- a layer's `stat` must be one vellumplot has, and a facet variable must
  not be empty (refused for a trusted spec too);

- inline dates and date-times must be whole `YYYY-MM-DD` and
  `YYYY-MM-DD hh:mm:ss` text, times of day numbers of seconds, and a
  column's time zone must be one of
  [`OlsonNames()`](https://rdrr.io/r/base/timezones.html) (or `""`, the
  session's zone);

- a function named as text (`fun`, `fun.min`, `fun.max`, `fun.data`,
  `distribution`, and
  [`mark_signif()`](https://r-vellum.github.io/vellumplot/reference/mark_signif.md)'s
  `method`) must be one string: one of the functions above, `"mad"`,
  `"IQR"`, `"quantile"`, a summary (`"mean_se"`, `"mean_cl_normal"`,
  `"mean_sdl"`, `"median_hilow"`), a d/p/q distribution function
  (`"qnorm"`, `"dexp"`, ...) or a test (`"t.test"`, `"wilcox.test"`,
  `"var.test"`, `"ks.test"`, `"kruskal.test"`);

- the arguments passed on in `method.args`, `fun.args`, `args` and
  `params` may be numbers and logicals, and text only for these
  arguments: `family` (`"gaussian"`, `"binomial"`, `"poisson"`,
  `"Gamma"`, `"inverse.gaussian"`, `"quasi"`, `"quasibinomial"`,
  `"quasipoisson"`, and loess's `"symmetric"`), `na.action`
  (`"na.omit"`, `"na.exclude"`, `"na.fail"`, `"na.pass"`), `method`
  (mgcv's `"REML"`, `"ML"`, `"GCV.Cp"`, `"P-REML"`, `"P-ML"`, `"fREML"`,
  and quantreg's `"br"`, `"fn"`, `"pfn"`, `"sfn"`, `"fnc"`, `"conquer"`,
  `"ppro"`, `"lasso"`), `surface` (`"interpolate"`, `"direct"`) and
  `statistics` (`"approximate"`, `"exact"`, `"none"`). Any other text
  value is refused;

- a `formula` must be text or a `{".formula": "..."}` record, never
  another object.

The refusal is a `vellumplot_unsafe_spec` error naming the field and the
offending piece;
[`spec_diagnose()`](https://r-vellum.github.io/vellumplot/reference/spec_diagnose.md)
reports it as a diagnostic. An expression that passes is evaluated in a
sandbox holding only the allowed functions, never in the global
environment, and a formula in a child of it that adds the basis
functions.

A spec built in R
([`vplot()`](https://r-vellum.github.io/vellumplot/reference/vplot.md)
and the `mark_*()` functions) is code you ran yourself and is not
checked. To read a spec you wrote that uses other functions, pass
`trusted = TRUE`.

Data is **inlined** when small (at most a few thousand cells and
all-atomic columns) and otherwise stored **by reference** (name +
content hash + column schema); a by-reference spec needs
`from_spec(spec, data = )` to recompile.

## See also

[`spec_to_json()`](https://r-vellum.github.io/vellumplot/reference/spec_to_json.md),
[`spec_to_vegalite()`](https://r-vellum.github.io/vellumplot/reference/spec_to_vegalite.md),
[`vplot_from_spec()`](https://r-vellum.github.io/vellumplot/reference/spec_diagnose.md)

## Examples

``` r
p <- vplot(mtcars) |> mark_point(x = wt, y = mpg, color = cyl)
spec <- as_spec(p)
spec$layers[[1]]$mark
#> [1] "point"
p2 <- from_spec(spec)
```
