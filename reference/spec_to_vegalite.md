# Convert between a vellumplot spec and a Vega-Lite specification

`spec_to_vegalite()` translates a
[PlotSpec](https://r-vellum.github.io/vellumplot/reference/PlotSpec.md)
into a [Vega-Lite](https://vega.github.io/vega-lite/) specification;
`spec_from_vegalite()` translates one back. Both are layered grammars of
graphics, so the mapping is direct for the common cases — marks,
encodings, scales (domain / log-sqrt type / categorical range / title /
a diverging colour's midpoint as `domainMid`), `bin` + `count`,
faceting, inline data, and the plot title.

## Usage

``` r
spec_to_vegalite(plot, json = FALSE)

spec_from_vegalite(vl, data = NULL, env = globalenv(), trusted = FALSE)
```

## Arguments

- plot:

  A
  [PlotSpec](https://r-vellum.github.io/vellumplot/reference/PlotSpec.md).

- json:

  For `spec_to_vegalite()`, return a JSON string instead of a list.

- vl:

  A Vega-Lite spec as a parsed list or a JSON string.

- data:

  Optional data frame for a Vega-Lite spec whose data is external.

- env:

  Environment channel expressions are re-quoted in (for
  `spec_from_vegalite()`, and only when `trusted = TRUE`).

- trusted:

  For `spec_from_vegalite()`, whether the Vega-Lite spec is trusted
  code. By default (`FALSE`) it is untrusted input, read like
  [`spec_from_json()`](https://r-vellum.github.io/vellumplot/reference/spec_to_json.md)
  reads one: field names that become expressions (a facet field) are
  checked against an allowlist before anything is evaluated, and refused
  with a `vellumplot_unsafe_spec` error otherwise. See the Security
  section of
  [`from_spec()`](https://r-vellum.github.io/vellumplot/reference/as_spec.md).

## Value

`spec_to_vegalite()` returns a Vega-Lite spec (a list, or JSON string if
`json = TRUE`); `spec_from_vegalite()` returns a
[PlotSpec](https://r-vellum.github.io/vellumplot/reference/PlotSpec.md).

## Details

Vega-Lite has no R expressions, so a channel mapped to an expression of
columns (`y = abs(y)`) exports as a column of its values, named after
the expression's text and added to the inline data; the chart draws as
the plot does, and a message (of class `vellumplot_vl_as_values`) names
the expressions, apart from the warnings about features dropped.

The plot title exports with the frame
[`theme()`](https://r-vellum.github.io/vellumplot/reference/theme_gray.md)'s
`plot.title.position` aligns it with: `"group"`, the data area, for
`"panel"` and `"bounds"`, the whole view with its axes, for `"plot"`. On
import a title's `frame` sets `plot.title.position`; a title with none
takes the frame Vega-Lite gives it (a single or layered view's group, a
faceted view's bounds). A blank title (`labs(title = NULL)` or `""`)
exports no `title`. A subtitle exports as the title's `subtitle` (under
a blank title text when the plot has no title, as Vega draws no title
with an empty text) and reads back; a title or subtitle given as an
array of lines imports joined by newlines. Vega-Lite has no place for a
caption or a tag, so they are reported and left out.

On import the `config` block sets the theme where it can: the font size
(in px, read at 96 to the inch as points) and colour of the axis labels
and titles (`axis`, `axisX`, `axisY`), the legend labels and title
(`legend`) and the plot title and subtitle (`title`). The keys it does
not read are reported in one note, less `view`, the view defaults Altair
writes on every spec. The export writes the same settings back as a
`config` block where the theme's differ from the theme a read plot
starts from (its preset, or the default for
[`theme()`](https://r-vellum.github.io/vellumplot/reference/theme_gray.md)
tweaks on an unthemed plot): the axis text per axis (`axisX`, `axisY`),
sizes in px at 96 to the inch. Other custom theme elements are reported
as dropped.

A position scale's `limits` given as a function export as the limits it
gives over the trained range (on a discrete scale, the levels it gives,
in order); on a free facet axis, whose limits differ by panel, they are
reported and left out.

A time of day (`hms`) exports as a `temporal` field, its clock time on 1
January 1970 UTC on a `utc` scale labelled `%H:%M:%S`, an x or y axis
with the ticks vellumplot draws (as `axis.values`, `date_breaks` too),
and imports as `hms` on a time scale again. Vega-Lite has no time-of-day
type: a time past 24 hours is labelled with its hour of the day, and
imports as a date-time. A discrete channel over times of day reads them
as text.

Free facet scales and
[`resolve_scale()`](https://r-vellum.github.io/vellumplot/reference/resolve_scale.md)
map to the facet's Vega-Lite `resolve`: an independent scale becomes
`resolve.scale`, with its axis (`x`/`y`) or legend made independent too.
On import, a facet-level `resolve.scale` comes back as the resolve
lattice; an independent axis or legend over a shared scale, and a
resolve between the layers of one view (e.g. a dual axis), have no
vellumplot equivalent and are reported.

A channel is titled as the plot titles its axis or legend: by the
scale's `name`, else its
[`labs()`](https://r-vellum.github.io/vellumplot/reference/labs.md)
entry, else (Vega-Lite's default) its field. A blank one
(`labs(x = NULL)`) is a null title, which draws none. A title imports as
the scale's `name`.

A box plot with a `color` and no `fill` exports its white boxes, and the
colour also maps to Vega-Lite's `stroke`, so the outlines, whiskers and
median take it, as vellumplot draws them; Vega-Lite would fill the
boxes. Beside a `fill`, the `color` exports as Vega-Lite's `stroke`,
which draws the outlines, whiskers and median (the median with no fill
of its own, where Vega-Lite would fill it white); a `fill` alone keeps
the grey20 outlines, whiskers and median as a constant `stroke`, which
reads back as the box plot's default colour. Beside a `fill`, the
outliers are filled points in a constant stroke, as vellumplot draws
them; a mapped `color` beside a `fill` fills them in the boxes' colour,
ringed in the stroke, which is reported. On import, a box plot's colour
encoding is its `fill`, as Vega-Lite fills the boxes with it, and its
`stroke` its `color`, unless the boxes are white and the colour is also
on `stroke`, as this export writes an outlined box plot.

A pie or donut
([`mark_pie()`](https://r-vellum.github.io/vellumplot/reference/mark_pie.md),
[`mark_donut()`](https://r-vellum.github.io/vellumplot/reference/mark_pie.md))
exports as Vega-Lite's `arc`: its values stacked on `theta`, whose scale
`range` runs from `start` + 2 pi back to `start` (for `direction = -1`,
which turns `start` the other way too, from `-start` up to 2 pi -
`start`), so the slices sit where vellumplot draws them, a donut's hole
as the mark's `innerRadius` (a share of the default radius), and levels
in an order of their own stacked by it (a computed `order` field). An
arc imports as a pie (a donut with an `innerRadius` the export wrote),
in the polar coordinate its theta range gives; an arc with Vega-Lite's
own range is drawn with `direction = -1`, as Vega-Lite draws it. A theta
that sums a field reads as that field; any other aggregate is refused. A
hole in pixels is its share of Vega-Lite's radius, half the shorter side
of the view (200 pixels square by default); one as wide as the circle is
reported.

A step
([`mark_step()`](https://r-vellum.github.io/vellumplot/reference/mark_area.md))
exports as a line with Vega-Lite's matching step `interpolate`, which
imports as a step again. Any other interpolation (`"monotone"`,
`"basis"`, ...) and the points or outline Vega-Lite draws over a line or
area (`point`, `line`) have no vellumplot equivalent on the layer: the
import draws the plain line or area and reports them.

A bar, area, tile or pie is filled with its `fill` inside a `color`
outline, and a `color` alone fills it. With a `fill`, the `fill` exports
as Vega-Lite's `color`, which fills these marks, and the `color` as its
`stroke`; a `color` alone stays Vega-Lite's `color`. On import, a colour
encoding on a bar, area, rect or arc is its `fill` and a stroke its
`color` (an outline alone with the mark's own fill, or Vega-Lite's
default blue); a hollow mark (`filled: false`) keeps its colour as
`color`, with a transparent `fill`.

Stacked bars and areas whose fill levels are in another order than
Vega-Lite's ascending one stack by an `order` computed from the levels,
so the first level is on top, as vellumplot stacks it; a reversed stack
(`position_stack(reverse = TRUE)`) sorts that order ascending, the first
level at the bottom. The import leaves the computed order out and reads
an ascending one as `reverse = TRUE`.

A bar or area layer's position is the `stack` of its value channel:
[`position_stack()`](https://r-vellum.github.io/vellumplot/reference/position.md)
writes none (Vega-Lite stacks bars and areas that share a band by
default, grouped or not),
[`position_fill()`](https://r-vellum.github.io/vellumplot/reference/position.md)
writes `"normalize"`, and any other position writes `null`, so the bars
overlap; a count, one bar per band, writes none.
[`position_dodge()`](https://r-vellum.github.io/vellumplot/reference/position.md)
and
[`position_dodge2()`](https://r-vellum.github.io/vellumplot/reference/position.md)
also offset the groups inside each band on `xOffset` (`yOffset` for
horizontal bars); Vega-Lite has no offset on a continuous axis, so
dodged bars there overlap, and a dodge `width` other than 0.9 (the band
Vega-Lite offsets across) is not exported, both reported. Only a
discrete channel groups the marks, as in ggplot2, and a text mark's
label never does. Vega-Lite keeps a slot for every group in each band,
so where a band lacks a group it leaves a gap that vellumplot's dodge
fills by widening the others. The import reads these back: a bar or area
with no `stack` is stacked, as Vega-Lite draws it, unless it is an
ungrouped count. A dodge of any other mark (points, text, error bars) is
an offset along its discrete position axis in the same way; on import an
offset on such a mark is a dodge across 0.9 of the band.

A discrete y writes `scale: {reverse: true}` (and so does its
`yOffset`), as vellumplot, like ggplot2, puts the first level at the
bottom where Vega-Lite puts it at the top. On import, a discrete y with
no such `reverse` (a spec written elsewhere) is reversed, so it draws
its first level at the top, as Vega-Lite does: its `sort` array, the
data's order (a null `sort`) or ascending order (a `"descending"` sort
runs the other way), over the fields of every layer on y together (their
own data included), and each free panel's own levels. A null category is
where Vega-Lite draws it: on top with no sort, among the values a sort
array or a null `sort` leaves to the data's order, and at the bottom
with a `"descending"` sort. The y column becomes a factor in reverse (a
null an NA level, unless it is on top); a scale `domain`, or a field
another channel reads too, is reversed as the y limits instead. A sort
by another channel or field is reported and leaves the order as it is,
as does `reverse: true`. Layers that sort y in different ways are sorted
ascending, as Vega-Lite merges them, and reported; a null `sort` leaves
the order to the other layers'.

A position scale's `oob` is not exported: Vega-Lite has no censoring
scale, so its limits export as the scale's `domain` and the rows outside
them stay in the data (drawn past the axis), where vellumplot removes
them (or squishes them, with `oob = "squish"`). Filter the data first
for the same counts. Nor is the censoring of the colour, fill, size and
alpha scales: values outside their limits export as they are.

A
[`position_nudge()`](https://r-vellum.github.io/vellumplot/reference/position.md)
shift on a continuous, untransformed axis exports as a `calculate`
transform that adds it to the field (`vellumplot_nudge_x`, titled with
the field's name; a missing value stays missing), which the import reads
back as the shift, in a faceted plot too. A shift on a discrete,
temporal or transformed axis, on a bar or area, on a computed position,
that differs between rows, or whose copy's name is already a column is
reported; one given per row but equal on every row is that one shift.
The text marks' own `nudge_x` and `nudge_y` (in mm) export as the text
mark's `dx` and `dy` in pixels (96 to the inch, `dy` pointing down),
which the import reads back as the nudges; a nudge that differs by row
is reported, as Vega-Lite takes `dx` and `dy` only as mark properties.

A histogram exports the bins vellumplot draws as its `bin`'s `extent`
(the outer edges), `step` and `nice: false`, in whole epoch milliseconds
for a date or date-time, where `bin: true` would let Vega-Lite pick its
own; the extent spans a whole number of steps, so bins read back export
the same numbers. These import as `binwidth` and `boundary`, and every
imported bin as `closed = "left"`, as Vega-Lite bins. A frequency
polygon
([`mark_freqpoly()`](https://r-vellum.github.io/vellumplot/reference/mark_histogram.md))
exports the same bins as explicit `bin`, `aggregate`, `impute` and
`calculate` transforms, which count a bin with no data, and the empty
bin its padding adds at each end, as 0, so Vega-Lite draws its line down
to zero there as vellumplot does; these import as the frequency polygon,
a weighted one with its `weight`. One over dates keeps the channel's
`bin`, and Vega-Lite, which draws no point for an empty bin, joins the
bins on either side of one: reported. Uneven `breaks`, bins on a
transformed axis and bins of free facet panels have no such form and
export `bin: true`, reported. Vega-Lite's bins are closed on the left,
so a value on an inner edge of bins closed on the right (the default)
counts in the next bin there, reported.

Limits with an open end (`limits = c(NA, 10)`) export the other end
alone, as the scale's `domainMin` or `domainMax`, and import as such
limits.

A rule at a constant intercept
([`mark_rule()`](https://r-vellum.github.io/vellumplot/reference/mark_point.md)
with `y = 5`) exports it as the `datum` of its position channel, in the
data's units (a date or date-time, or a number on a date or date-time
axis, as a DateTime), and a rule's datum imports as its intercept: a
number as it is, a date (a DateTime or date text) as the
[`as.Date()`](https://rdrr.io/r/base/as.Date.html) call that makes it, a
date-time as its seconds since 1970 (date-time text with no zone in
local time, as Vega-Lite reads it), and text, on an axis another layer
reads as categories, as a rule at that category; any other datum is
reported. On a discrete axis an intercept is a band position
(`xintercept = 2` is the second level) and exports as its level; one
between or past the bands exports too, and is reported as drawn
differently, as Vega-Lite draws it in a band of its own. A rule at a
datum takes one empty row of data of its own, so Vega-Lite draws it once
rather than once per row of the plot's data; a plot of that rule alone
still writes its data at the top level and the rule as a one-view
`layer`, so a layer added after import draws the data. Several
intercepts (`yintercept = c(2, 4)`) export as rows of the layer's own
data, which import back as the intercepts (reported in a faceted plot,
whose inner view takes no data), less any missing one; an intercept
mapped to a column is reported, and one read from a variable that is no
column (`y = h`) exports as its value. Vega-Lite draws a rule with both
an x and a y datum as a point, so a rule given both keeps its y and
reports its x.

On any other mark, a channel that is one constant (`y = 3`, `x = "b"`,
`y = as.Date("2020-01-05")`) exports as its `datum`, which Vega-Lite
reads on the channel's scale, as vellumplot does. A datum imports as
that constant: a number or text as it is, a date as the
[`as.Date()`](https://rdrr.io/r/base/as.Date.html) call that makes it,
and a `text` datum as a constant label. A date-time datum is reported. A
number on a discrete axis is a band of its own: it exports as text,
which Vega-Lite sorts among the levels as vellumplot does, and a number
imported there, which Vega-Lite does not sort among text, adds its band
after the bands of the layers above it (below them on a discrete y),
where Vega-Lite places it.

Every field carries its Vega-Lite `type`, read from the trained scale:
`quantitative` for a continuous or binned scale, `temporal` for a date
or date-time one, `ordinal` for a discrete scale over an ordered factor
and `nominal` for any other discrete scale. A discrete field whose
levels run in another order than Vega-Lite's ascending one (a factor's)
carries them as its `sort`, and so does a facet field whose panels
follow a factor's levels. On import, a `sort` array orders its field as
a factor: the array's values first, then the field's other values in the
order they first appear in the data, as Vega-Lite draws them; a null
`sort`, or a sort `order` with no `field` on a channel, orders it by the
data alone (a facet sorts its panels ascending all the same). A discrete
x sorted `"descending"` imports with its levels in that order, and a
null on a discrete x sorted by its values is an NA level where Vega-Lite
draws it: first in ascending order (the default), last in descending
order. A descending field another channel reads too keeps its order
there, and a discrete x sorted by another channel or field, which
vellumplot cannot follow, is reported. Layers that sort x in different
ways are sorted ascending, as Vega-Lite merges them, and reported; a
null `sort` leaves the order to the other layers'. Colours, constant or
in a scale's `range`, export as hex, as Vega reads no R colour names
("grey50"). A discrete colour or fill scale writes its levels as the
scale's `domain` with the colours vellumplot draws them in (its palette,
else the default one, where Vega-Lite would draw its own) as its
`range`; missing values are a null level drawn in `na.value`, with an
"NA" legend key; on import, that null level becomes the scale's
`na.value` again. A continuous colour or fill draws its missing values
in `na.value` too (Vega-Lite would leave those rows out), with no legend
key, as in vellumplot. A continuous colour or fill with no colours of
its own writes the gradient vellumplot draws as 17 colours in its
`range` (Vega-Lite would draw its blues), except a diverging one (a
`midpoint`). A binned colour or fill
([`scale_color_binned()`](https://r-vellum.github.io/vellumplot/reference/scale_fill_binned.md),
[`scale_color_steps()`](https://r-vellum.github.io/vellumplot/reference/scale_fill_binned.md))
writes a `threshold` scale: its inner breaks as the `domain` and the
colour vellumplot draws each bin in as the `range`. Vega-Lite's
thresholds are closed on the left, so a value on a break takes the next
bin's colour there, reported. A threshold scale imports as a binned one
on those breaks that draws each bin in its colour from the `range`. A
point mark says whether it is `filled` (Vega-Lite's point is hollow by
default): hollow when every shape it draws is open (`"circle open"`, pch
0-14), filled otherwise, with each open shape among filled ones written
as an outline path. Shapes Vega has no name for (`"cross"`, `"star"`)
export as SVG paths, and a shape scale writes vellumplot's shapes for
its levels. A point in a bordered shape (pch 21-25) exports its `fill`
as Vega-Lite's `fill` and its `color` as the `stroke` around it (black
by default). Point sizes, vellumplot's marker radius in mm, export as
the symbol areas Vega-Lite reads (a size scale writes the areas it draws
at stops over its range, a discrete one an ordinal scale of one area per
level, with missing values a null level at the area of its `na.value`),
and read back in mm on import. A size legend over dates, date-times or
times of day lists the keys vellumplot draws, with the format of their
labels, on a `utc` scale (for date-times in UTC; see the zones of
date-time axes below, which legends share). A continuous scale whose
stops lie on
[`scale_size()`](https://r-vellum.github.io/vellumplot/reference/scale_size.md)'s
or
[`scale_radius()`](https://r-vellum.github.io/vellumplot/reference/scale_size.md)'s
curve reads back as that scale; other evenly spaced stops are kept, and
the scale interpolates the area between them, as Vega-Lite does. A field
name's dots and brackets are escaped (`Sepal\.Length`), as Vega-Lite
would read them as a nested property, and the field is titled with its
name as it is; a discrete one writes its levels as the scale's domain,
and a facet on one facets on a copy of the column under a plain name.
The import reads them all back. (Vega-Lite reads no field whose name
holds a backslash.) Date-times export as ISO 8601 in UTC, and a date or
date-time x or y axis on a `utc` scale with the ticks vellumplot draws
(as `axis.values`) and the d3 format of its tick labels, so a viewer in
another time zone sees the same labels. A scale's `date_labels` is
written as that format, its strftime conversions translated to d3's; one
d3 lacks (`%C`, `%Z`) or writes otherwise (the locale's `%c`, `%x`,
`%X`) drops the format, reported. The padding flags d3 shares with
glibc's strftime (`%-d` unpadded, `%_d` space-padded, `%0d` zero-padded)
pass through; R's own strftime (macOS, Windows) prints them as they are.
The import reads the ticks back as the scale's breaks and the format as
its `date_labels`; a d3 conversion strftime has no portable form of (an
unpadded `%-d`, `%c`, `%x`, `%X`) leaves the labels to vellumplot,
reported. A date-time in the session's time zone (no `tzone`) keeps
Vega-Lite's local time scale, which labels it in the viewer's zone; one
in a named zone, which Vega-Lite cannot hold, is labelled in UTC and
reported. A colour, fill or size legend over date-times follows the same
rule (Vega-Lite then picks a local or named zone's keys, labelled in
vellumplot's format). On import, inline values of a `temporal` field
become a `Date` (bare `YYYY-MM-DD` values) or a `POSIXct`: in UTC on a
`utc` scale, and in the session's time zone on a local one, where a
date-time with no offset is read as local time, as a browser reads it (a
time the zone skips moves forward, and one it passes twice is the
earlier). A DateTime object (in a domain or axis values) is a UTC time
with `utc: true` and a local time without.

Each mark carries the stroke width vellumplot draws it with (a constant
`linewidth`, else the mark's default) and a point or rug its opacity, as
Vega-Lite's defaults differ (a 2 px line, points at 70% opacity); on
import, a width other than the default reads back as `linewidth` and a
mark's opacity as `alpha`. A mark with no `color` or `fill` carries the
colour vellumplot draws it in (black points and lines, grey35 bars,
white box plots outlined in grey20, in the theme's
[`element_geom()`](https://r-vellum.github.io/vellumplot/reference/element_geom.md)
ink and paper), where Vega-Lite would draw it blue. On import, a mark's
`color`, `fill` and `stroke` read as constant colours (`color` as the
fill of a filled mark, `stroke` as a filled mark's outline). As
Vega-Lite ranks them, an encoding of the same colour outranks each, and
any colour encoding `color`; the default colour the export writes reads
back as none. A mark's `fill` or `stroke` beside a mapped colour is
reported and left out. Every imported colour (a mark's, an encoding's
`value`, a scale's `range`) is read as CSS reads it, into hex: keywords
such as `"teal"` (and CSS's own `"gray"` and `"green"`),
[`rgb()`](https://rdrr.io/r/grDevices/rgb.html) and `hsl()`; one that is
no CSS colour is reported and left out.

An identity colour or fill
([`scale_color_identity()`](https://r-vellum.github.io/vellumplot/reference/scale_color_identity.md))
exports a null `scale`, which draws the field's values as CSS colours
(an R colour name CSS lacks, such as "grey40", is reported), and a null
scale imports as an identity scale.

A continuous x or y scale whose data leaves zero out exports
`scale: {zero: false}`, as Vega-Lite otherwise stretches a quantitative
position axis to zero. A layer's `tooltip =` is Vega-Lite's `tooltip`
channel: a column exports as that field, any other expression as the
fields it reads (reported). On import, one tooltip field becomes that
column, and an array of fields (or `tooltip: true`) a "title: value"
line per field. A layer's `href =` is Vega-Lite's `href` channel, which
a Vega view opens on a click: a column exports as that field and a
string as the one link; any other expression is reported. Both import
back as the layer's `href`; a conditional link imports as its default
field or value, and its `condition` is reported. A tooltip or link field
that varies within the rows one aggregated element stands for (a counted
bar, a bin) is left out and reported, as vellumplot drops it too. A box
plot's box and a frequency polygon's whole line are one element in
Vega-Lite, where vellumplot keeps a box's first link and one per bin: a
field that varies within a box or along a line would split it, so it is
left out and reported. One constant within each element is kept. Other
interactive arguments (`data_id`, `onclick`, ...) are reported.

A scale's explicit `breaks` are the `values` of its axis or legend
(dates as DateTime objects in UTC), and read back as its breaks on
import. A hidden legend (`guides(color = "none")`) is a null `legend`,
which reads back as a hidden guide. Vega-Lite draws no minor gridlines,
so a position scale's `minor_breaks` and a date or time axis's
`date_minor_breaks` are reported and left out.

The bridge covers a **documented subset** (see the "Specs, agents, and
interoperability" article). Anything it cannot map — polar/flipped
coordinates, layer effects, patterns, statistical marks without a
Vega-Lite equivalent, a jittered or sina position — is **reported** via
a warning listing the dropped features, never silently diverged.

A stat exports where Vega-Lite computes it: the bin stat as `bin`, the
count stat as a `count` aggregate, the density stat as a `density`
transform (with Vega-Lite's own bandwidth unless `bw` is a number; a
density of `y`, `mark_density(y = )`, on a horizontal area), and a
summary by a named function (`fun = "mean"`, `"median"`, `"min"`,
`"max"`, `"sum"`, `"var"`, `"sd"`) as an aggregate of the value axis,
its mean and standard error (`fun.data = "mean_se"`) on an error bar as
the `"stderr"` extent. This holds for a stat drawn by another mark
(`mark_line(stat = "density")`) too.
[`mark_ecdf()`](https://r-vellum.github.io/vellumplot/reference/mark_ecdf.md)
exports as the transforms that compute it per group (a running count of
the sorted values, or a running sum of its `weight`, over the group's
total, a run of tied values as one step) on a step line, and imports
back as
[`mark_ecdf()`](https://r-vellum.github.io/vellumplot/reference/mark_ecdf.md).
Vega-Lite has no row at an axis end, so a padded ECDF (`pad = TRUE`)
runs from the layer's smallest to its largest value (per panel on a free
axis) rather than from panel edge to panel edge. The axis a density or
ECDF computes takes the title the plot gives it (a scale's `name` or
[`labs()`](https://r-vellum.github.io/vellumplot/reference/labs.md)),
else the computed name (`"density"`, `"ecdf"`); an ECDF's reads back as
the axis name. A density's transform imports back as the density stat
(its bandwidth as `bw`, its stacking as the position, a title other than
the computed name as the axis name), as does any `density` transform
whose estimate a position channel reads; its `counts`, `cumulative`,
`extent` and step settings are reported. Other stats are reported.

A layer's own data (a layer's `data =`) exports as that layer's `data`:
its rows inline as `values`, up to the size the plot's data is written
inline at, else by name (`"layer2"`), as the plot's data is. A faceted
plot's inner view takes no data of its own, so there it is reported. On
import, a layer's own inline `data` `values` are its data, as a layer's
`data =`, and an empty `values` array is a layer with no rows, which
draws nothing, as in Vega-Lite. A view `transform` the export did not
write (a `filter`, a `calculate`, ...) is reported and not applied, as
is a layer's data given by name or URL. A channel that reads a field
such a transform makes (its `as`, `fold`'s `key` and `value`) is
reported and left out, as the data has no such column.
`spec_from_vegalite()` reads one view, single, layered or faceted: a
`concat`, `hconcat`, `vconcat` or `repeat` view, or one with neither a
`mark` nor a `layer`, is refused with a `vellumplot_vl_unsupported`
error. A field that names no column of the data is refused with a
`vellumplot_missing_field` error.

[`expand_limits()`](https://r-vellum.github.io/vellumplot/reference/expand_limits.md)
writes no layer: its x and y values extend the x and y scale domains of
the other layers (`scale: {domain: {unionWith: [...]}}`), as it widens
the scales without drawing. A missing value, or one the scale cannot
show (a value \<= 0 on a log scale, \< 0 on a sqrt scale), is left out,
as the scale leaves it out. Its values for another aesthetic are
reported as dropped. Values given with a facet variable
(`expand_limits(y = 100, cyl = 4)`) widen only that variable's panels in
the plot, but a Vega-Lite domain is shared by the panels, so the export
widens every panel and warns that it draws them differently. An
[`annotate()`](https://r-vellum.github.io/vellumplot/reference/annotate.md)
layer exports as a layer with its own data, as a layer's `data =` does;
a `"rect"` is Vega-Lite's `rect`, its `xmin`/`xmax` and `ymin`/`ymax` on
`x`/`x2` and `y`/`y2`. A position at `-Inf` or `Inf`, in an annotation
or any other layer, is drawn at the view's edge, as the plot draws it at
the panel's edge, so
`annotate("rect", xmin = -Inf, xmax = 0, ymin = -Inf, ymax = Inf)`
shades the full height left of 0 and `mark_rect(ymin = -Inf)` runs from
the bottom; positions that mix infinite and finite values across a
layer's rows are reported, as Vega-Lite leaves those rows out. On import
a position value at the view's edge (`0`, `"width"` or `"height"`
pixels) reads back as `-Inf` or `Inf`, and a `rect` with both ends on
`x` and on `y` as
[`mark_rect()`](https://r-vellum.github.io/vellumplot/reference/mark_rect.md)
(a `rect` with fewer ends as
[`mark_tile()`](https://r-vellum.github.io/vellumplot/reference/mark_tile.md)).

## See also

[`as_spec()`](https://r-vellum.github.io/vellumplot/reference/as_spec.md),
[`spec_to_json()`](https://r-vellum.github.io/vellumplot/reference/spec_to_json.md)

## Examples

``` r
p <- vplot(mtcars) |> mark_point(x = wt, y = mpg, color = cyl)
vl <- spec_to_vegalite(p)
vl$mark
#> $type
#> [1] "point"
#> 
#> $strokeWidth
#> [1] 1
#> 
#> $opacity
#> [1] 1
#> 
#> $filled
#> [1] TRUE
#> 
```
