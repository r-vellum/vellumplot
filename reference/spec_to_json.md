# Serialize a plot to / from a JSON spec string

`spec_to_json()` renders a
[PlotSpec](https://r-vellum.github.io/vellumplot/reference/PlotSpec.md)
as a JSON string (via
[`as_spec()`](https://r-vellum.github.io/vellumplot/reference/as_spec.md));
`spec_from_json()` parses one back into a `PlotSpec` (via
[`from_spec()`](https://r-vellum.github.io/vellumplot/reference/as_spec.md)).
This is the portable wire format for the LLM / agent tooling and the
Vega-Lite bridge. See
[`as_spec()`](https://r-vellum.github.io/vellumplot/reference/as_spec.md)
for the serializable subset and its guarantees.

## Usage

``` r
spec_to_json(plot, pretty = TRUE)

spec_from_json(json, data = NULL, env = globalenv(), trusted = FALSE)
```

## Arguments

- plot:

  A
  [PlotSpec](https://r-vellum.github.io/vellumplot/reference/PlotSpec.md).

- pretty:

  Whether to pretty-print (default `TRUE`).

- json:

  A JSON spec string (or a path to a `.json` file).

- data, env:

  Passed to
  [`from_spec()`](https://r-vellum.github.io/vellumplot/reference/as_spec.md)
  — a data frame for a by-reference spec, and the environment channel
  expressions are re-quoted in (used only when `trusted = TRUE`).

- trusted:

  Passed to
  [`from_spec()`](https://r-vellum.github.io/vellumplot/reference/as_spec.md).
  By default (`FALSE`) the spec is untrusted input: every expression,
  formula and function name in it is checked against an allowlist before
  anything is evaluated (see the Security section). `TRUE` runs them as
  ordinary R code; use it only for a spec you wrote yourself.

## Value

`spec_to_json()` returns a length-1 JSON string; `spec_from_json()`
returns a
[PlotSpec](https://r-vellum.github.io/vellumplot/reference/PlotSpec.md).

## Details

Numbers are written in the fewest digits that read back to the same
double, so inline data, limits and breaks survive a round trip bit for
bit. JSON has no infinity or NaN, so `Inf`, `-Inf` and `NaN` are written
as the strings `"Inf"`, `"-Inf"` and `"NaN"` and read back as numbers;
`NA` is written as `null`.

## Security

A JSON spec can hold R code as text (a channel `"expr"`, a facet
variable, a formula, a function name such as `"fun": "mean"`), and JSON
often comes from outside the session: an LLM agent, a file, a web
request. So `spec_from_json()` reads it as untrusted. Each expression
may only use data columns, constants, operators and a fixed set of pure
functions ([`log()`](https://rdrr.io/r/base/Log.html),
[`factor()`](https://rdrr.io/r/base/factor.html),
[`paste()`](https://rdrr.io/r/base/paste.html),
[`after_stat()`](https://r-vellum.github.io/vellumplot/reference/after_stat.md),
...; the full list is under Security in
[`from_spec()`](https://r-vellum.github.io/vellumplot/reference/as_spec.md)),
and is evaluated in a sandbox that holds just those. Anything else, such
as `{`, `<-`, [`system()`](https://rdrr.io/r/base/system.html),
[`get()`](https://rdrr.io/r/base/get.html) or `::`, is refused with a
`vellumplot_unsafe_spec` error that names the field and the function,
before any of the spec runs. Function names and options given as text in
a layer's parameters must come from fixed lists too, and a key a spec
record does not have is refused. If you wrote the spec yourself and it
calls other functions, read it with `trusted = TRUE`.

## See also

[`as_spec()`](https://r-vellum.github.io/vellumplot/reference/as_spec.md),
[`spec_schema()`](https://r-vellum.github.io/vellumplot/reference/spec_schema.md),
[`vplot_from_spec()`](https://r-vellum.github.io/vellumplot/reference/spec_diagnose.md)

## Examples

``` r
p <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
json <- spec_to_json(p)
p2 <- spec_from_json(json)
```
