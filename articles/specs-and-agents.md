# Specs, agents, and interoperability

Because a `PlotSpec` is plain, inspectable data behind a compiler (see
[the compiler
article](https://r-vellum.github.io/vellumplot/articles/the-compiler.md)),
a plot can be turned into a portable *document* — serialized, generated
by a model, translated to another engine, and traced back to its data.
This article covers the four capabilities that build on that.

## The spec round-trip

[`as_spec()`](https://r-vellum.github.io/vellumplot/reference/as_spec.md)
turns a plot into a nested list;
[`from_spec()`](https://r-vellum.github.io/vellumplot/reference/as_spec.md)
rebuilds it. The JSON form is the wire format.

``` r

p <- vplot(mtcars) |>
  mark_point(x = wt, y = mpg, color = factor(cyl)) |>
  labs(title = "Fuel economy")

spec <- as_spec(p)
str(spec$layers[[1]], max.level = 2)
#> List of 3
#>  $ mark       : chr "point"
#>  $ encoding   :List of 3
#>   ..$ x    :List of 1
#>   ..$ y    :List of 1
#>   ..$ color:List of 1
#>  $ stat_params:List of 1
#>   ..$ auto: logi FALSE

json <- spec_to_json(p)
identical(as_spec(spec_from_json(json))$layers, as_spec(p)$layers)
#> [1] TRUE
```

The serializer covers the **encoding-level grammar** exactly. Anything a
portable document cannot carry — custom transform *functions*, gradient
paints, hand-drawn
[`vl_sketch()`](https://r-vellum.github.io/vellumplot/reference/vl_sketch.md)
geometry, a secondary axis whose transform is an R function rather than
a formula, `sf` CRS objects, a layer’s own data too large to write
inline — is **refused** with a classed `vellumplot_unserializable` error
naming the slot, never silently dropped. A pattern fill from
[`pattern_stripe()`](https://r-vellum.github.io/vellumplot/reference/patterns.md)
and its siblings is carried as its constructor and arguments and rebuilt
from them; one built with
[`vellum::vl_pattern()`](https://r-vellum.github.io/vellum/reference/vl_pattern.html)
directly is refused. (Theme is the one exception: the preset name, the
`base_size` and `base_family` it was built with, and scalar settings
round-trip; custom element overrides drop with a warning, since styling
is orthogonal to the data spec.) Data is inlined when small and stored
by reference (a content hash + column schema) otherwise.

## Generating plots from an agent

The serializable spec makes vellumplot a safe target for LLM / agent
generation: the agent emits *data* (a spec) that you validate and render
with your own trusted code, and the few expressions in it are checked
against an allowlist before they are evaluated (see
[Security](#security)). Three pieces support the loop.

[`spec_fields()`](https://r-vellum.github.io/vellumplot/reference/spec_fields.md)
grounds the model in the real columns and inferred types:

``` r

spec_fields(mtcars)
#>    name         type   class n_unique            examples
#> 1   mpg quantitative numeric       25    21.0, 22.8, 21.4
#> 2   cyl quantitative numeric        3             6, 4, 8
#> 3  disp quantitative numeric       27       160, 108, 258
#> 4    hp quantitative numeric       22        110, 93, 175
#> 5  drat quantitative numeric       22    3.90, 3.85, 3.08
#> 6    wt quantitative numeric       29 2.620, 2.875, 2.320
#> 7  qsec quantitative numeric       30 16.46, 17.02, 18.61
#> 8    vs quantitative numeric        2                0, 1
#> 9    am quantitative numeric        2                1, 0
#> 10 gear quantitative numeric        3             4, 3, 5
#> 11 carb quantitative numeric        6             4, 1, 2
```

[`vplot_from_spec()`](https://r-vellum.github.io/vellumplot/reference/spec_diagnose.md)
validates a generated spec against the data and returns structured
diagnostics — the machine-readable repair loop — instead of a traceback:

``` r

bad <- spec
bad$layers[[1]]$encoding$x$field <- "weight" # a hallucinated column
d <- spec_diagnose(bad, data = mtcars)
d$ok
#> [1] FALSE
d$diagnostics[[1]]
#> $severity
#> [1] "error"
#> 
#> $field
#> [1] "weight"
#> 
#> $message
#> [1] "Unknown field 'weight'."
#> 
#> $hint
#> [1] "Available fields: mpg, cyl, disp, hp, drat, wt, qsec, vs, am, gear, carb."
```

[`mcp_serve()`](https://r-vellum.github.io/vellumplot/reference/mcp_serve.md)
runs a pure-R [Model Context Protocol](https://modelcontextprotocol.io)
server exposing `get_schema`, `list_fields`, and `render_spec` tools.
Point an agent at the bundled launcher:

``` sh
Rscript -e 'vellumplot::mcp_serve()'
```

[`vplot_ask()`](https://r-vellum.github.io/vellumplot/reference/vplot_ask.md)
is a model-agnostic convenience: give it a `responder` function
(wrapping any model or MCP client) and it assembles the grounding
payload and validates the result.

### Security

A spec still carries R code as text: a channel expression such as
`"factor(cyl)"`, a facet variable, a smoothing formula, a function name
such as `fun = "mean"`. An agent can be steered by text it read (prompt
injection), so
[`spec_from_json()`](https://r-vellum.github.io/vellumplot/reference/spec_to_json.md),
[`spec_from_vegalite()`](https://r-vellum.github.io/vellumplot/reference/spec_to_vegalite.md),
[`from_spec()`](https://r-vellum.github.io/vellumplot/reference/as_spec.md),
[`spec_diagnose()`](https://r-vellum.github.io/vellumplot/reference/spec_diagnose.md),
[`vplot_from_spec()`](https://r-vellum.github.io/vellumplot/reference/spec_diagnose.md)
and
[`vplot_ask()`](https://r-vellum.github.io/vellumplot/reference/vplot_ask.md)
read a spec as **untrusted** by default. Every expression is checked
against an allowlist before anything runs: data columns, constants,
operators, and a fixed set of pure functions
([`log()`](https://rdrr.io/r/base/Log.html),
[`sqrt()`](https://rdrr.io/r/base/MathFun.html),
[`round()`](https://rdrr.io/r/base/Round.html),
[`factor()`](https://rdrr.io/r/base/factor.html),
[`cut()`](https://rdrr.io/r/base/cut.html),
[`ifelse()`](https://rdrr.io/r/base/ifelse.html),
[`paste()`](https://rdrr.io/r/base/paste.html),
[`after_stat()`](https://r-vellum.github.io/vellumplot/reference/after_stat.md),
…; the full list is in
[`?from_spec`](https://r-vellum.github.io/vellumplot/reference/as_spec.md)).
Function names and options given as text in a layer’s settings come from
fixed lists as well, and a key a spec record does not have is refused.
Whatever passes is evaluated in a sandbox that holds only the allowed
functions. Anything else is refused before it runs, with a
`vellumplot_unsafe_spec` error that names the field and the function:

``` r

evil <- spec
evil$layers[[1]]$encoding$x <- list(expr = 'system("echo pwned")')
d <- spec_diagnose(evil, data = mtcars)
d$diagnostics[[1]]$message
#> [1] "Refusing to evaluate layers[[1]]$encoding$x in an untrusted spec.\n✖ `system()` is not an allowed function.\nℹ A spec read from JSON may only use data columns, constants, operators and a\n  fixed set of pure functions.\nℹ If you wrote this spec yourself, read it with `trusted = TRUE`."
```

The MCP server never relaxes this. `render_spec` writes only inside the
directory given as `mcp_serve(out_dir = )` (by default the session’s
temporary directory), and the tools read CSV files only inside
`mcp_serve(data_dir = )` (by default the working directory). For a spec
you wrote yourself that calls other functions, pass `trusted = TRUE`:

``` r

mine <- spec
mine$layers[[1]]$encoding$x <- list(expr = "vapply(wt, sqrt, numeric(1))")
p_mine <- from_spec(mine, trusted = TRUE)
```

## Vega-Lite interoperability

[`spec_to_vegalite()`](https://r-vellum.github.io/vellumplot/reference/spec_to_vegalite.md)
and
[`spec_from_vegalite()`](https://r-vellum.github.io/vellumplot/reference/spec_to_vegalite.md)
translate a plot to and from a
[Vega-Lite](https://vega.github.io/vega-lite/) specification.

``` r

vl <- spec_to_vegalite(
  vplot(mtcars) |> mark_point(x = wt, y = mpg, color = cyl)
)
str(vl, max.level = 2)
#> List of 4
#>  $ $schema : chr "https://vega.github.io/schema/vega-lite/v5.json"
#>  $ data    :List of 1
#>   ..$ values:List of 32
#>  $ mark    :List of 4
#>   ..$ type       : chr "point"
#>   ..$ strokeWidth: num 1
#>   ..$ opacity    : num 1
#>   ..$ filled     : logi TRUE
#>  $ encoding:List of 3
#>   ..$ x    :List of 3
#>   ..$ y    :List of 3
#>   ..$ color:List of 3
```

### Coverage

The bridge covers a documented subset; anything it cannot map is
reported (a warning), never silently diverged.

| vellumplot | Vega-Lite | mapped |
|----|----|----|
| `mark_point/line/area/bar/rule/text/boxplot/rug/errorbar` | `point/line/area/bar/rule/text/boxplot/tick/errorbar` | ✅ both ways |
| `mark_pie` / `mark_donut` (with its polar coordinate) | `arc` + `theta` (`innerRadius` for the hole) | ✅ both ways |
| `mark_tile`, `mark_step` | `rect`, `line` (`step-after`) | ✅ export |
| encodings `x/y/color/fill/size/shape/alpha/label`, `xmin/xmax/ymin/ymax` | `x/y/color/size/shape/opacity/text`, `x2/y2`; beside a `fill`, a bar’s, area’s, tile’s, pie’s or box plot’s outline `color` as `stroke` | ✅ |
| field type from the trained scale: continuous, date / date-time, discrete, ordered factor | `type`: `quantitative`, `temporal`, `nominal`, `ordinal` (temporal fields import as dates) | ✅ both ways |
| `scale_*` domain, `transform` (log/sqrt), categorical range (the default palette too), `name` | `encoding.scale.{domain,type,range}`, `.title` | ✅ |
| `mark_histogram` (`stat="bin"`), its bins | `bin` (`extent`, `step`) + `aggregate:"count"` | ✅ both ways |
| counted `mark_bar(x =)` / `mark_bar(y =)` (`weight =`), horizontal bars | `aggregate:"count"` (`"sum"`) without `bin`, `mark.orient:"horizontal"` | ✅ both ways (`orient` imports as `orientation =`) |
| `facet_wrap` / `facet_grid` | `facet` / `row` + `column` | ✅ |
| free facet scales, `resolve_scale(... = "independent")` | `resolve.scale` + `resolve.axis` (x/y) / `resolve.legend` | ✅ both ways (facets only) |
| inline data, plot title | `data.values`, `title` | ✅ |
| layer effects, patterns, sketch | — | ⚠ dropped (reported) |
| polar / flipped coordinates | — | ⚠ dropped (reported) |
| the density stat ([`mark_density()`](https://r-vellum.github.io/vellumplot/reference/mark_tile.md), `mark_line(stat = "density")`) | `density` transform (grouped by the discrete channels; a numeric `bw` as `bandwidth`, else Vega-Lite’s own bandwidth) | ✅ export |
| [`mark_ecdf()`](https://r-vellum.github.io/vellumplot/reference/mark_ecdf.md) (`weight =`, `pad =`) | `joinaggregate` + `window` (a running count, or sum of the weight, over each group’s sorted values, ties as one step) on a `line` with `step-after` (`step-before` along y); padding rows to the layer’s smallest and largest value, which vellumplot draws to the panel edges | ✅ both ways |
| summaries (`mark_summary(fun = "mean")`, `stat = "summary"` with `fun = "median"` and the like), counts (`stat = "count"`) | `aggregate` of the value axis (`mean`, `median`, `min`, `max`, `sum`, `variance`, `stdev`, `count`); `fun.data = "mean_se"` on an error bar as `extent: "stderr"` | ✅ export |
| other stats (`smooth`, `quantile`, `ellipse`, …), summaries with other functions | — | ⚠ dropped (reported) |
| date-times in a named time zone (`tz = "America/New_York"`) on an axis or legend | `scale.type: "utc"` | ⚠ labelled in UTC (reported) |

Vega-Lite knows two time zones: UTC and the viewer’s own. Dates and
date-times in UTC export on a `utc` scale with the ticks and labels
vellumplot draws, and date-times in the session’s zone (no `tzone`) on
Vega-Lite’s local scale, which labels them in the viewer’s zone. A
date-time in any other named zone has nowhere to go: it exports on a
`utc` scale, where Vega-Lite picks its own ticks at UTC times and labels
them in UTC with vellumplot’s label format, and the export reports the
zone it drops. A New York axis that vellumplot ticks at local midnights
(“Jan 02” at 05:00 UTC in winter) is ticked at UTC midnights in
Vega-Lite, five hours earlier (four in summer). For the same ticks and
labels in both, set the column’s zone to UTC before plotting
(`attr(x, "tzone") <- "UTC"` moves no instant, only how it is labelled).
Leaving the zone unset is no match either: the export then writes no
tick values, so Vega-Lite picks its own ticks, and labels them in the
viewer’s zone, which matches vellumplot’s labels only when it is the
zone of the R session that drew the plot.

A discrete field whose values mix JSON numbers and text (`"b"`, `2`,
`"a"`, `10`) imports as text. When a layer adds a number to its axis as
a `datum`, the two can order the axis differently. Vega sorts the values
together with the datum, but it compares a number with a text as neither
smaller nor larger, so the order it draws (`b, 2, a, 5, 10`) follows the
data’s row order more than any sort.
[`spec_from_vegalite()`](https://r-vellum.github.io/vellumplot/reference/spec_to_vegalite.md)
sorts them all as text (`10, 2, 5, a, b`). Write such a field as all
text or all numbers to get the same axis in both.

## Provenance: tracing a plot back to its data

Every drawn element keeps a stable id tying it to the data rows that
produced it.
[`provenance_join()`](https://r-vellum.github.io/vellumplot/reference/provenance_join.md)
surfaces that alongside the element’s device-pixel geometry:

``` r

pj <- provenance_join(p)
pj[, c("id", "mark", "n_rows")]
#>                 id  mark n_rows
#> 1 layer-1-point-g1 point     32
pj$rows[[1]] # the source-data rows behind the first element
#>  [1]  1  2  3  4  5  6  7  8  9 10 11 12 13 14 15 16 17 18 19 20 21 22 23 24 25
#> [26] 26 27 28 29 30 31 32
```

A figure can also carry a fingerprint of its data, so it verifies
against the data it was drawn from:

``` r

svg <- plot_svg(p, manifest = TRUE)
plot_verify(svg, mtcars)$ok # TRUE
#> [1] TRUE
plot_verify(svg, mtcars[1:5, ])$ok # FALSE — different data
#> [1] FALSE
```

[`provenance_payload()`](https://r-vellum.github.io/vellumplot/reference/provenance_payload.md)
exposes the same element → rows mapping as a payload a host (such as
vellumwidget) can use for click-to-source interaction.
