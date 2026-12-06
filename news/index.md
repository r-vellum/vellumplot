# Changelog

## vellumplot (development version)

### Breaking changes

- A position scale’s default `oob` censors, as in ggplot2: with `limits`
  (`scale_x_continuous(limits =)`,
  [`xlim()`](https://r-vellum.github.io/vellumplot/reference/lims.md),
  [`lims()`](https://r-vellum.github.io/vellumplot/reference/lims.md)),
  a value outside them becomes `NA` and is not drawn, with the “Removed
  n rows containing missing values or values outside the scale range”
  warning. Every layer follows the one rule the bin layers follow since
  VP-321, decided in one place: a point, text, tile, raster cell,
  segment or bar row outside the limits is removed before the stat; a
  statistic (a boxplot, a smooth, a density, a dot plot) summarises only
  the rows inside them; a line, path, step or area breaks at such a row.
  After the stat and the position adjustment a layer that draws one
  element per row is censored again, with a second warning (“… after the
  stat and position adjustment”), as ggplot2 warns from the geom: a
  histogram or count bar taller than the limits, a stacked bar reaching
  past them, a bar whose baseline (0) is outside them, and a dodged bar
  beyond them (VP-357). A value within a billionth of the limits’ range
  of a limit counts as on it. Before, the default kept such values, drew
  them where they fell and let the panel clip them. `oob = "keep"` (or
  [`scales::oob_keep`](https://scales.r-lib.org/reference/oob.html))
  brings that back, `oob = "squish"` draws them on the limit, and
  `coord_cartesian(xlim =, ylim =)` zooms without removing anything; it
  no longer censors at its own limits under `oob = "censor"` either
  (VP-336).

  The counts match ggplot2’s for the marks that draw rows and the
  statistical marks, with these differences: what a stat computes for a
  line, an area, a density, a smooth’s band or a contour is not censored
  after the stat (the panel clips it); a histogram’s end bins hanging
  past the limits along its binned axis, and a hex or dot plot’s edge
  cells, are kept; a path’s interior gaps count as removed rows
  (VP-179), and so do an error bar’s or rect’s rows outside the limits,
  which ggplot2 does not count; and
  [`mark_rule()`](https://r-vellum.github.io/vellumplot/reference/mark_point.md)
  /
  [`mark_abline()`](https://r-vellum.github.io/vellumplot/reference/mark_abline.md)
  are not censored (the panel clips them).
  [`spec_to_vegalite()`](https://r-vellum.github.io/vellumplot/reference/spec_to_vegalite.md)
  does not export the censoring.

- Secondary axes draw tick marks, inward from the top and right panel
  edges as the primary ones are drawn from the bottom and left, with the
  axis’s `axis.ticks` element; they drew none, so
  `dup_axis(labels = NULL)` left nothing on that side (VP-362, VP-308).

- An x-axis title that wrapped to its room would be taller than a panel
  row is left out with the overrun warning; a 50-word title on a 3 in
  plot wrapped to ten lines and shrank the panel to a fifth of its
  height without a word (VP-365).

- An aligned composition’s cell wraps a long x-axis title to its panels’
  width and a long secondary y-axis title to their height, as a lone
  plot does; both ran on one line past their cell and the page. A title
  too long even wrapped is left out of that cell alone, with the overrun
  warning (VP-366, VP-359).

- A legend beside the panels whose key columns would take more than two
  thirds of the width it shares with the panels is left out with the
  overrun warning, rather than squeeze them: a 12-key legend on a 5 in
  by 1.5 in plot left a quarter of the width to the panel (VP-367). Such
  a legend, and one that cannot fit even wrapped (VP-339), now goes
  before the drop step, so the plot no longer also gives up rows (an
  x-axis title, say) that it has room for once the legend is gone.

- In an aligned composition, a cell’s legend beside its panels that is
  taller than the room it has (up to the nearest cell above or below it
  that has a legend beside its panels too, else the figure’s edge) packs
  into key columns that fit, and one that does not fit even so (or whose
  columns would take more than two thirds of the width it shares with
  the cell’s panels) is left out of that cell with the overrun warning;
  two such legends ran into each other (VP-364).

- An independent composition (`design =`, nested or faceted cells)
  leaves its collected legend out with the overrun warning when it runs
  off the box even wrapped into columns or rows, when its key columns
  would take more than two thirds of the box’s width, or when a cell
  beside it is still shorter than 5 mm across once it gave up its axis
  rows (the threshold an aligned composition’s drop step uses, though
  its cells are measured on their own boxes). Before, it took the whole
  figure and squeezed the cells away (VP-360).

- A legend beside the panels honours a vertical `legend.justification`
  (`"top"`, `"bottom"`, or `c(x, y)`): it keeps to the panel rows, clear
  of the title bands, when it fits beside them, and stays centred in its
  column when it does not. It was always centred (VP-361).

- A legend guide with more keys than its page has room for splits its
  keys into columns (beside the panels) or rows (above or below them)
  instead of running off the page: a lone plot’s 36-key legend on a 3 in
  page drew past its top and bottom edges. Keys fill each column top to
  bottom, each row left to right. A legend that cannot fit even so (one
  key row taller, or one key wider, than the page) is left out with the
  overrun warning (VP-278, VP-339).

- `legend.justification` places a legend above or below the panels along
  its row (`"left"`, `"right"`, or a number); it was always centred. A
  justified legend wraps its guides within the panels’ width (VP-343).

- An aligned composition’s collected legend is in the drop order: a
  figure too small for it leaves it out just before its cells’ legends
  on that side, after every axis kind, and the warning names the “figure
  legend”. Before, it was kept while the cells’ rows went (VP-272).

- A long [`md()`](https://r-vellum.github.io/vellumplot/reference/md.md)
  title, subtitle or caption wraps to its width by its rich runs,
  keeping each run’s style; CJK text without spaces breaks between any
  two characters; and a word longer than the line breaks between its
  characters. All three were clipped at the page edge. A rich or CJK
  axis title wraps the same way when it is wrapped (VP-342).

- A long secondary y-axis title wraps to the panels’ height as the
  primary one does, and one too long even wrapped is left out with the
  overrun warning (its tick labels stay); it overran the plot before
  (VP-340).

- An x-axis title wider than the room under the panels on a known width
  (a narrow inset, a plot drawn as a mark, a small plot) wraps to that
  room on as many lines as it takes, breaking a word wider than the
  room. When those lines leave the panels too short, the overrun warning
  leaves it out like any other row. It reached outside the box before
  (VP-277).

- Rotated y tick labels hang from the ticks, as rotated x labels do
  since VP-281: their near side meets the ticks instead of sitting at a
  fraction of a column as wide as the widest rotated label, which put a
  label anchored at its start (`hjust = 0`) into the panel (VP-338).

- The secondary y axis of a
  [`facet_wrap()`](https://r-vellum.github.io/vellumplot/reference/facet_wrap.md)
  row whose last column is empty is drawn beside the row’s last panel,
  as the x axis of an incomplete column sits under its last panel; it
  was at the grid’s right edge (VP-276).

- Unturned tick labels that collide thin by the overlap rule whatever
  the panel’s size: labels needing one to four times the panel (dense
  breaks, 40 bar categories, small faceted cells) overprinted before.
  Labels that fit, or only touch, are all kept, and so are turned labels
  until the panel is squeezed (VP-273).

- A secondary axis whose tick labels all thin away gives back its label
  row but keeps its title; the warning names the “secondary x tick
  labels”. The title went with the labels before (VP-280).

- An independent composition counts its nested-composition cells when it
  decides whether its title, subtitle and caption must go, as it counts
  its plot cells (VP-240): `hconcat(vconcat(p, p), vconcat(p, p))` on a
  short page now leaves out the figure bands before its cells’ x-axis
  titles and tick labels, instead of keeping them (VP-275).

- An aspect-locked panel
  ([`coord_fixed()`](https://r-vellum.github.io/vellumplot/reference/coord_cartesian.md),
  a map, a theme `aspect.ratio`) that leaving a direction’s labels out
  would grow by less than a quarter no longer gives them up: a panel
  locked twenty times wider than tall, on a page whose width binds,
  dropped its y-axis title and tick labels to grow half a millimetre
  taller. Such a panel’s overrun warning says it has almost no room,
  without leaving anything out. A panel under 2.5 mm, or one the drops
  do grow, drops as before (VP-346).

- Polar radius labels whose glyphs would overlap on a small panel thin
  by the overlap rule (ones that only touch are kept), and go with the
  angle labels when those are left out (the warning names the “angle and
  radius labels”). They overlapped on the top spoke before (VP-344).

- Polar angle labels of a lone polar plot pull in only when they would
  leave the room beside the panel: a polar plot on a wide page keeps its
  rim at 0.8 of the panel and its labels outside it. Since VP-288 they
  were pulled into the panel box however much room there was (VP-345).

- Rotated x tick labels
  (`theme(axis.text.x = element_text(angle = 90, hjust = 1))`, or 45
  degrees) hang from the ticks, as unrotated labels do. Long ones sat a
  fifth of their tall row below the ticks (about 31 px on a 6 x 4 in
  plot) and ran into the x-axis title. A label anchored at its start
  (`hjust = 0`) sits on the row’s bottom, as in ggplot2. The secondary x
  axis’s rotated labels sit on the panel the same way (VP-281).

- A composition’s figure title, subtitle and caption, and a cell’s own
  title in
  [`hconcat()`](https://r-vellum.github.io/vellumplot/reference/concat.md)
  /
  [`vconcat()`](https://r-vellum.github.io/vellumplot/reference/concat.md),
  wrap to their width as a lone plot’s do. They stayed on one line and
  ran off the page: a long figure title on a 3 in figure reached x = 584
  px, and a right-aligned caption started left of the page (VP-282).

- A legend above or below the panels whose guides are wider together
  than the room it has wraps them into rows: a collected legend of a
  composition (aligned and independent) and a lone plot’s legend of
  several guides. It was centred on one row and cut off at both page
  edges. A legend that fits keeps its one row (VP-283).

- A legend beside the panels taller than the room the title bands leave
  wraps its guides into columns that keep clear of the title, subtitle,
  tag and caption bands whose text reaches its column (a right-aligned
  or wrapped title, say); when one guide alone is too tall, the bands
  step off the legend’s column and wrap to the columns they keep. A
  legend on a short plot overprinted a right-aligned title before
  (VP-284).

- In an independent composition (`design =`) with a collected legend
  beside its cells, the cells next to the legend, plots and nested
  compositions alike, keep their margin, which the legend’s gap gives
  back, so identical cells get identical panels and the cells on that
  edge stay aligned: the cell next to the legend had a panel about a
  fifth wider. The legend is drawn over the cells, still `panel.spacing`
  from the nearest panel (VP-285).

- A y-axis title longer than the panels are tall wraps to their height,
  onto at most three lines; one that needs more (or has a word longer
  than the panels) is left out with the “Not enough height” warning, in
  an aligned composition only from the cell it does not fit; a secondary
  y axis keeps its title. It ran over the cell’s title, or off the page
  (VP-286).

- The layout solve reads an aspect-locked panel
  ([`coord_fixed()`](https://r-vellum.github.io/vellumplot/reference/coord_cartesian.md),
  a map, a theme `aspect.ratio`) as it is drawn: one `null` size in both
  directions, so a panel the height squeezes to a sliver gives up the
  rows above and below it (title, x-axis title, tick labels) and warns
  that the panels still have almost no room. It collapsed to a few
  pixels with no warning (VP-287).

- On a small polar panel (a plot drawn as a mark, a tiny page) the angle
  labels pull in, and the rim with them, so they keep inside the panel
  and clear of the rim; the radius labels keep the rim below the panel’s
  top. A panel too small even for that leaves the angle labels out with
  the overrun warning. They were clipped at the panel’s edge (VP-288).

- [`mark_histogram()`](https://r-vellum.github.io/vellumplot/reference/mark_histogram.md),
  [`mark_freqpoly()`](https://r-vellum.github.io/vellumplot/reference/mark_histogram.md)
  and
  [`mark_bin2d()`](https://r-vellum.github.io/vellumplot/reference/mark_tile.md)
  lay their bins over the trained range of the panel’s position scale,
  as ggplot2 does from `scale$dimension()`, not over the layer’s own
  values in each panel. Under fixed facet scales every panel shares the
  same breaks (a free axis keeps one range per panel, or per grid column
  or row); another layer, or a rule’s intercept, that widens the axis
  widens the bins; and a scale’s `limits` (an `NA` end keeps the data’s)
  set the range. The bins follow the axis transform (log, square root,
  reverse) and a horizontal histogram’s y scale. A row a bin stat would
  bin outside the limits is removed before binning, as ggplot2 censors
  it, also under the default `oob`; it counts in the layer’s “Removed n
  rows … outside the scale range” warning and in
  [`spec_diagnose()`](https://r-vellum.github.io/vellumplot/reference/spec_diagnose.md)’s
  `limits` column. With `oob = "squish"` it is binned at the limit, and
  with `oob = "keep"` it is kept, so it lands in an outer bin or outside
  the bins (counted as outside the bin breaks). An animation’s keyframes
  bin over the range of all its states, so the breaks stay put as its
  frozen axes do. Histograms, frequency polygons and 2-D bins on faceted
  plots, with other layers, or with limits now match ggplot2 4.0’s
  `layer_data()` counts and edges. A single-layer, unfaceted plot
  without limits bins over the same range as before, though `bins` with
  a `boundary` can change (VP-319, under Bug fixes) (VP-303, VP-321).

- [`plot_manifest()`](https://r-vellum.github.io/vellumplot/reference/plot_manifest.md)‘s
  `spec_hash` for a plot with a pattern fill now hashes the whole spec,
  since the spec can carry the pattern (VP-261); it used to hash only
  the layers’ marks, aesthetics and stats.

- [`mark_bin2d()`](https://r-vellum.github.io/vellumplot/reference/mark_tile.md)
  and
  [`mark_hex()`](https://r-vellum.github.io/vellumplot/reference/mark_tile.md)
  on a transformed position scale
  ([`scale_x_log10()`](https://r-vellum.github.io/vellumplot/reference/scale_x_continuous.md),
  [`scale_y_sqrt()`](https://r-vellum.github.io/vellumplot/reference/scale_x_continuous.md),
  a `trans`, or `scale_*_reverse()`) now bin in transformed space, as
  ggplot2 does, so their cells are regular on the axis: on lognormal
  data with log axes they fill the panel with many cells instead of
  piling into a few in one corner. Their cell centres are mapped back to
  data units; `width` and `height` are in transformed units. The
  [`mark_bin2d()`](https://r-vellum.github.io/vellumplot/reference/mark_tile.md)
  cells are drawn from their edges, now in its output as `xmin`, `xmax`,
  `ymin` and `ymax`. A value the transform cannot map (a zero on a log
  axis) is left out with the layer’s one “Removed n rows” warning
  (VP-224).

- [`mark_bin2d()`](https://r-vellum.github.io/vellumplot/reference/mark_tile.md)
  lays its bins by ggplot2 4.0’s `geom_bin_2d()` rule: bins of width
  range / (`bins` - 1) aligned to 0, so on a single layer with free
  scales its cells and counts match ggplot2’s. It used to split the
  range into `bins` equal bins starting at the minimum. The range is the
  trained scale’s (see the VP-303 entry above) (VP-304).

- [`position_nudge()`](https://r-vellum.github.io/vellumplot/reference/position.md)
  shifts a mark’s whole x and y families (`xmin`, `xmax`, `xend`, and
  the y ones), as ggplot2 does, not only `x` and `y`, so a nudged
  [`mark_bin2d()`](https://r-vellum.github.io/vellumplot/reference/mark_tile.md)
  cell moves whole (VP-224).

- Smooths, quantile lines, ellipses, hulls and 2-D density contours on a
  transformed position scale
  ([`scale_y_log10()`](https://r-vellum.github.io/vellumplot/reference/scale_x_continuous.md),
  [`scale_x_sqrt()`](https://r-vellum.github.io/vellumplot/reference/scale_x_continuous.md),
  a `trans`, or `scale_*_reverse()`) now compute in transformed space,
  as ggplot2’s stats do, and match ggplot2’s numbers.
  [`mark_smooth()`](https://r-vellum.github.io/vellumplot/reference/mark_histogram.md)
  fits the transformed values, so `method = "lm"` on a log `y` is a
  straight line on that axis and its band stays above 0 (it reached -12
  where ggplot2’s lowest value is 0.39);
  [`mark_quantile()`](https://r-vellum.github.io/vellumplot/reference/mark_quantile.md)
  fits the transformed values too (on a reversed `y` its 0.25 line is
  the data’s upper quartile, as in ggplot2);
  [`mark_ellipse()`](https://r-vellum.github.io/vellumplot/reference/mark_ellipse.md),
  [`mark_hull()`](https://r-vellum.github.io/vellumplot/reference/mark_ellipse.md),
  [`mark_contour()`](https://r-vellum.github.io/vellumplot/reference/mark_contour.md)
  and
  [`mark_density_2d()`](https://r-vellum.github.io/vellumplot/reference/mark_density_2d.md)
  are computed on the axes as drawn, and a 2-D density’s levels are per
  transformed unit. A value the transform cannot map (a zero on a log
  axis) is left out with the layer’s one “Removed n rows containing
  non-finite values” warning. A `z` surface given on a grid that is
  regular in data units is contoured on its uneven transformed grid, so
  the lines stay on their level (VP-223).

- A stat output on a transformed position scale that falls outside the
  transform’s range now stops at the axis origin instead of folding
  back, for every stat that computes in transformed space (histograms,
  densities, summaries, smooths, ellipses, contours). On a square-root
  axis a histogram bin straddling 0 starts at 0 (its edge folded to a
  positive value), and a summary range, smooth band or ellipse dipping
  below 0 is held at 0, where ggplot2 draws it past the origin. Where
  the transform’s range ends at an infinite data value
  ([`scales::transform_exp()`](https://scales.r-lib.org/reference/transform_exp.html)
  below 0) the value is left out instead (a smooth band has a gap
  there), and a transform with no such range
  ([`scales::transform_reciprocal()`](https://scales.r-lib.org/reference/transform_reciprocal.html))
  is only inverted, so stat output is never infinite (VP-223).

- [`mark_boxplot()`](https://r-vellum.github.io/vellumplot/reference/mark_boxplot.md)
  on a transformed value axis
  ([`scale_y_log10()`](https://r-vellum.github.io/vellumplot/reference/scale_x_continuous.md),
  [`scale_y_sqrt()`](https://r-vellum.github.io/vellumplot/reference/scale_x_continuous.md),
  a `trans`; or the x axis of a horizontal box plot) now computes its
  quartiles, whiskers and outliers in transformed space, as ggplot2’s
  `stat_boxplot()` does, so its boxes match ggplot2’s. On a log axis the
  1.5 IQR rule applies to the logged values: a lognormal sample that
  flagged a long tail of upper outliers now has a symmetric box with
  none, as in ggplot2. Weighted quartiles (`weight`) are taken of the
  transformed values too.
  [`mark_halfeye()`](https://r-vellum.github.io/vellumplot/reference/mark_halfeye.md)
  and
  [`mark_interval()`](https://r-vellum.github.io/vellumplot/reference/mark_halfeye.md)
  summarise the same way, as ggdist does: on a log axis their intervals
  are quantiles of the logged values and `point = "mean"` gives the
  geometric mean.
  [`mark_outlier_label()`](https://r-vellum.github.io/vellumplot/reference/mark_outlier_label.md)
  flags outliers on the transformed values too, so on a log axis it
  labels the points the box plot draws as outliers (its labels still
  read the data values). On
  [`scale_y_binned()`](https://r-vellum.github.io/vellumplot/reference/scale_x_binned.md)
  a box plot or interval now summarises the values snapped to their bin
  centres, as ggplot2’s binned scale maps them before the stat (an upper
  whisker can end a bin lower). A value the transform cannot map (a zero
  on a log axis) is now left out of the box or interval, where it
  entered the summary as a value the axis cannot show; the layer’s
  “Removed n rows” warning counts it as before (VP-225).

- Densities, dot plots, summaries and marginals on a transformed
  position scale
  ([`scale_x_log10()`](https://r-vellum.github.io/vellumplot/reference/scale_x_continuous.md),
  [`scale_y_sqrt()`](https://r-vellum.github.io/vellumplot/reference/scale_x_continuous.md),
  a `trans`, or `scale_*_reverse()`) now compute in transformed space,
  as ggplot2’s stats do, so their numbers match ggplot2’s.
  [`mark_density()`](https://r-vellum.github.io/vellumplot/reference/mark_tile.md)
  on a log axis estimates the density on that axis (its `density` is per
  log unit), where it estimated it in data units and drew a curve skewed
  to the left;
  [`mark_summary()`](https://r-vellum.github.io/vellumplot/reference/mark_boxplot.md)
  on a log `y` summarises the logged values, so its mean is the
  geometric mean and its `mean_se` range is symmetric on the axis;
  [`mark_dotplot()`](https://r-vellum.github.io/vellumplot/reference/mark_violin.md)
  bins with equal widths on the axis, and its `binwidth` is in
  transformed units.
  [`add_marginal()`](https://r-vellum.github.io/vellumplot/reference/add_marginal.md)
  follows its axis the same way. Window lines (`mark_line(window = )`)
  still compute on the data values in data order. A value the transform
  cannot map (a zero on a log axis) is left out with the layer’s one
  “Removed n rows containing non-finite values” warning and counted by
  [`spec_diagnose()`](https://r-vellum.github.io/vellumplot/reference/spec_diagnose.md)
  (VP-208).

- `labels = NULL` on a scale now hides its labels, as in ggplot2: an
  axis keeps its ticks without tick labels (and gives up their gutter),
  a legend keeps its keys without labels (the NA key’s too), a secondary
  axis drops its labels. It used to give the default labels. The default
  of every scale’s `labels` is now
  [`waiver()`](https://r-vellum.github.io/vellumplot/reference/waiver.md)
  (new, the same object as ggplot2’s
  [`waiver()`](https://r-vellum.github.io/vellumplot/reference/waiver.md)),
  which computes the labels; code that passed `labels = NULL` to get the
  defaults should drop the argument or pass
  [`waiver()`](https://r-vellum.github.io/vellumplot/reference/waiver.md)
  (VP-229).

- The ggplot2-style binned scales (`scale_*_steps()`, `_steps2()`,
  `_stepsn()`, `_fermenter()`, `_viridis_b()`, `scale_*_binned()` with
  its default `style = "extended"`, and
  [`scale_size_binned()`](https://r-vellum.github.io/vellumplot/reference/scale_size.md))
  no longer label their outer class boundaries, as ggplot2 does. Those
  boundaries are the limits: the data extremes around explicit `breaks`,
  or the rounded bin edges around computed ones. They still bound the
  outer classes, but
  [`guide_coloursteps()`](https://r-vellum.github.io/vellumplot/reference/guides.md)
  leaves the bar ends unlabelled (hp: 100 \| 150 \| 200 \| 250 \| 300,
  where it read 50 \| … \| 350) and the class legend reads the outer
  classes as “≤ 100” and “\> 300” instead of “\[50, 100\]” and “(300,
  350\]”. A limit that is itself a break keeps its label
  (`limits = c(0, 400)` labels 0 and 400). The new `show.limits = TRUE`
  on these scales, or on
  [`guide_coloursteps()`](https://r-vellum.github.io/vellumplot/reference/guides.md)
  and
  [`guide_bins()`](https://r-vellum.github.io/vellumplot/reference/guide_bins.md)
  (whose default is now `NULL`, following the scale), labels the limits
  again. The classic styles (`style = "quantile"`, `"jenks"`, …) still
  label every boundary (VP-232).

- A numeric column on an axis with an explicit discrete scale is now
  drawn as categories: `scale_x_discrete(limits = c("4", "6"))` on a
  numeric `cyl` shows the bands 4 and 6 and removes the other rows with
  the “Removed n rows” warning, where it drew a continuous axis labelled
  4.0 to 6.0.
  [`scale_x_discrete()`](https://r-vellum.github.io/vellumplot/reference/scale_x_continuous.md)
  alone gives one band per value, in numeric order, and a missing value
  its “NA” band; a labelling function gets the values as numbers, so
  `labels = scales::label_percent()` works as in ggplot2. This applies
  when every layer on the axis can draw categories (points, bars, lines,
  areas, boxplots, …). The axis is shared, so a layer that reads the
  column as numbers (a histogram’s or a smooth’s `x`) or draws its own
  geometry from it (a polygon) keeps the whole axis continuous, as
  before. Numeric `limits` (`limits = c(4, 6)`) now name the levels “4”
  and “6” instead of hiding every row silently (VP-212).

- Graph keys no longer contain the control character U+0001, which XML
  does not allow: the static SVG of an interactive graph (with
  [`mark_edges()`](https://r-vellum.github.io/vellumplot/reference/mark_graph.md)
  or
  [`mark_flow_map()`](https://r-vellum.github.io/vellumplot/reference/mark_graph.md)
  keyed) did not parse, for example in
  [`xml2::read_xml()`](http://xml2.r-lib.org/reference/read_xml.md). An
  edge’s key now joins its source, target and row with U+241E
  (`"v1\u241ev2\u241e1"`, was `"v1\001v2\0011"`), a flow-map branch
  carrying one edge appends `"\u241eflow"` to that edge’s key (was
  `"\001flow"`), and a branch merging several flows keys as
  `"flow\u241e<root>\u241eb<k>"`. None uses U+241F, where vellumwidget
  cuts a series key it shows or reports, so hover, click and selection
  all carry the whole key. An edge with no tooltip shows its key
  (`v1\u241ev2\u241e1`) in the tooltip and screen-reader fallback. Hosts
  that match on the old separators must switch (VP-181).

- Composition cells now use one key prefix in every layout: the cell id,
  `"cell-<k>"`, numbered depth-first across the whole figure. Aligned
  compositions used `"subplot-<N>"` (`"subplot-2:p1-1:l1:7"`, now
  `"cell-2:p1-1:l1:7"`), while the cell-by-cell layout already used
  `"cell-<k>"`, so a host matching keys on `subplot-` missed half the
  cases. Series keys and `row_keys` carry the same prefix. Two aligned
  compositions nested in one figure both numbered their cells from 1, so
  their default keys collided; they now get distinct cell ids. Repel
  label names and the provenance `panel` column name the cell in both
  layouts too (`"cell-2"` for an aligned cell, `"cell-2-panel-1-1"` for
  a cell laid out on its own); before, every cell laid out on its own
  used `"panel-r-c"`, so they collided. Hosts that match on the
  `subplot-` prefix must match on `cell-` instead; vellumwidget treats
  keys as opaque and needs no change (VP-167).

- An
  [`inset()`](https://r-vellum.github.io/vellumplot/reference/inset.md)
  plot’s mark keys now start with a scope of their own,
  `"cell-<k>:inset-<j>:"`, where `cell-<k>` is the first cell of the
  inset’s composition (the base plot’s, for an inset over one plot) and
  `<j>` counts its insets (`"cell-2:inset-1:p1-1:l1:7"`). Before, inset
  keys had no prefix (`"p1-1:l1:7"`), so
  `hconcat(inset(a, b), inset(c, d))` gave both insets the same keys and
  a host matching keys on `cell-` missed the inset marks. `<j>` usually
  matches the inset’s viewport index (`"inset-<k>"`), except when an
  enclosing composition with the same first cell numbered its insets
  first (as in `inset(hconcat(inset(a, x), b), y)`). Inset marks also
  carry the unprefixed key as their cross-view `join`, as composition
  cells do, so in vellumwidget they now take part in join-based linking:
  an incoming linked or crosstalk selection and `vw_select()` also
  select the inset’s copies, and a click on an inset mark sends its join
  (VP-182).

- An
  [`inset()`](https://r-vellum.github.io/vellumplot/reference/inset.md)
  plot’s panels are now named with the inset’s scope:
  `"cell-2-inset-1-panel-1-1"` instead of `"panel-1-1"`. The new name is
  used for the panel viewport (the SVG’s `data-vellum-panel` and
  `data-vellum-pan`), the provenance `panel` column and repel label
  names. The panel meta also gets `cell = "cell-2:inset-1"`. Before,
  every inset named its panels like a lone plot’s, so in
  `hconcat(inset(a, b), inset(c, d))` both insets had a panel called
  `"panel-1-1"`. vellumwidget finds a panel’s pan group by name, so a
  wheel zoom moved the first inset twice and left the second one still.
  Hosts that look up inset panels by `"panel-r-c"` must use the scoped
  name (VP-191).

- Strip and axis viewports in a composition are now scoped like its
  panels: a cell’s are `"cell-2-strip-1-1"`, `"cell-2-axis-x-3"` and
  `"cell-2-axis-title-y"`, an inset’s `"cell-2-inset-1-strip-1-1"`, and
  so on for `strip-col-*`, `strip-row-*`, `axis-y-*`, the secondary
  `axis-x2-*` / `axis-y2-*` and `axis-title-*`. The new names are used
  for the SVG’s `data-vellum-panel`, `scene_model()`’s `panels` and
  [`vellum::why_size()`](https://r-vellum.github.io/vellum/reference/why_size.html)
  /
  [`vellum::node_names()`](https://r-vellum.github.io/vellum/reference/node_names.html).
  Before, a faceted cell and a faceted inset both had a `"strip-1-1"`,
  and two aligned cells in one row both had an `"axis-y-<row>"`. A lone
  plot keeps the unscoped names. Code that selects strips or axes in a
  composition by the old names must use the scoped ones; vellumwidget
  matches both (VP-204).

- A plot’s frame, legend and marginal viewports are now scoped by its
  composition cell or inset, as its panels, axes and strips already
  were: `"plot"`, `"plot-background"`, `"panel-area"`, `"legend"`,
  `"legend-<position>"`, `"legend-inside"`, `"legend-panel-<r>-<c>"`,
  `"marginal-top"` and `"marginal-right"` become
  `"cell-2-plot-background"`, `"cell-1-inset-1-legend"` and so on.
  Before, they repeated once per cell and inset. The panel-area span an
  inside legend is anchored in is now `"legend-inside-anchor"` (was
  `"legend-inside"`, the same name as a legend a guide puts inside while
  the theme’s legend is outside). A legend collected for the whole
  figure, and every name of a lone plot, are unchanged. Code that looks
  these viewports up in a composition
  ([`vellum::why_size()`](https://r-vellum.github.io/vellum/reference/why_size.html),
  `scene_model()`’s `panels`, the SVG’s `data-vellum-panel`) must use
  the scoped names; vellumwidget needs its matching release, which finds
  a scoped plot background and treats every scoped legend as furniture
  (VP-222).

- A free facet scale’s axes are now named per panel by their layout
  tracks, `"axis-y-<row>-<col>"` (`scales = "free_y"`) and
  `"axis-x-<row>-<col>"` (`"free_x"`), because the panels of one layout
  row each draw a y axis (one layout column, an x axis) and shared one
  `"axis-y-<row>"` (`"axis-x-<col>"`). Axes of a shared scale keep their
  names. vellumwidget matches axes by prefix and needs no change
  (VP-221).

- Each sparkline in a
  [`vtable()`](https://r-vellum.github.io/vellumplot/reference/vtable.md)
  is now drawn as its own cell, so its viewports are named
  `"cell-<k>-panel-1-1"`, `"cell-<k>-plot"` and so on, numbered row by
  row; before, every sparkline was a `"panel-1-1"`. A keyed sparkline’s
  mark keys carry the cell too (`"cell-2:k1"`, was `"k1"`), so two rows
  no longer give the same keys (VP-220).

- An
  [`inset()`](https://r-vellum.github.io/vellumplot/reference/inset.md)’s
  viewport is now named by its scope, `"cell-<k>-inset-<j>"`
  (`"cell-1-inset-1"` for an inset over one plot), like the inset’s own
  panels (`"cell-<k>-inset-<j>-panel-1-1"`). It was `"inset-<k>"`, so
  `hconcat(inset(p, q), inset(r, q))` drew two `"inset-1"` viewports.
  Code that finds an inset by name
  ([`vellum::node_names()`](https://r-vellum.github.io/vellum/reference/node_names.html),
  `vellum::why_size(scene, "inset-1")`) must use the new name (VP-246).

- A nested composition that collects its own legend (when the
  composition around it keeps its guides) now names it
  `"comp-<n>-legend"`, `<n>` numbering the nested compositions depth
  first across the figure. Both inner compositions of
  `hconcat(vconcat(p, q, guides = "collect"), vconcat(r, p, guides = "collect"), guides = "keep")`
  named theirs `"legend"`. The top-level composition’s collected legend
  keeps the name `"legend"` (VP-244).

- A plot drawn as a mark (`annotate("grob", grob = <plot>)`) now names
  its viewports and keys its marks under its host: `"mark-<m>-plot"`,
  `"mark-<m>-panel-1-1"`, `"mark-<m>-legend"` and keys `"mark-<m>:..."`
  in a lone plot, `"cell-<k>-mark-<m>-panel-1-1"` and
  `"cell-<k>:mark-<m>:..."` in a composition cell, `<m>` counting the
  plots drawn as marks in the host. It used the host’s own names
  (`"plot"`, `"panel-1-1"`, `"axis-x-3"`, `"legend"`), so the two
  collided, and its keys were not scoped. Its panel also carries its
  scope as `cell` (`"mark-1"`), and its marks the unscoped key as their
  `join`, as an inset’s do (VP-257).

- [`position_dodge2()`](https://r-vellum.github.io/vellumplot/reference/position.md)
  gives every row at an x its own slot, as ggplot2’s does, not every
  group: two bars of one group at a category sit side by side instead of
  on top of each other, and a mapped `width` sizes each row’s slot. With
  nothing to dodge (one element per x) the elements keep their full
  width, as in ggplot2; a lone bar or box was narrowed by the padding. A
  box plot’s `position_dodge2(padding =)` is honoured. A dodged bar
  whose length is missing (or censored) still holds its slot, empty, as
  in ggplot2; the bars beside it took its room (VP-325).

- [`mark_violin()`](https://r-vellum.github.io/vellumplot/reference/mark_violin.md)
  dodges its groups by default (`position = "dodge"`, as ggplot2’s
  `geom_violin()`), side by side with no gap: grouped violins were drawn
  10% narrower, with the box plot’s dodge2 padding between them.

- As in ggplot2,
  [`position_dodge()`](https://r-vellum.github.io/vellumplot/reference/position.md)
  and
  [`position_dodge2()`](https://r-vellum.github.io/vellumplot/reference/position.md)
  without a `width` leave a point, text, label, line range or point
  range where it is, with a warning saying to set `width`: they were
  dodged across 90% of the band.
  [`position_dodge2()`](https://r-vellum.github.io/vellumplot/reference/position.md)
  gains `width` for these marks. An error bar or cross-bar dodged
  without a `width` splits its own width, as ggplot2 does, rather than
  90% of the band (VP-327).

- Stacking (`position = "stack"` / `"fill"`) on a transformed value axis
  (log, square root) adds the transformed heights and maps the stacked
  ends back, as ggplot2 does: bars on a log axis start at 1 and each
  adds its log height, where they summed data values before. Bars,
  areas, and stacked points, text and labels, in either orientation. A
  height the transform cannot map (0 or below on a log axis) stacks as
  nothing and is not drawn, counted in the “Removed n rows” warning;
  ggplot2 also drops a negative one, but draws a zero one from the
  panel’s bottom (VP-326).

- [`mark_histogram()`](https://r-vellum.github.io/vellumplot/reference/mark_histogram.md)
  and
  [`mark_freqpoly()`](https://r-vellum.github.io/vellumplot/reference/mark_histogram.md)
  abort, as ggplot2’s `stat_bin()` does, when the position they bin is
  discrete (a factor, character or logical: they binned a factor’s
  codes) and when both `x` and `y` are mapped (they binned `x` and
  ignored `y`). The error has class `vellumplot_stat_bin_input` and
  points to
  [`mark_bar()`](https://r-vellum.github.io/vellumplot/reference/mark_point.md)
  for counting categories (VP-327).

### New features

- [`mark_histogram()`](https://r-vellum.github.io/vellumplot/reference/mark_histogram.md)
  and
  [`mark_freqpoly()`](https://r-vellum.github.io/vellumplot/reference/mark_histogram.md)
  draw horizontally when `y` is mapped instead of `x`, as in ggplot2:
  the bins run along y, the counts along x (stacking, `"fill"` and
  `"dodge"` too), and the “count” title and the zero baseline move to x.
  On a transformed y axis
  ([`scale_y_log10()`](https://r-vellum.github.io/vellumplot/reference/scale_x_continuous.md),
  [`scale_y_reverse()`](https://r-vellum.github.io/vellumplot/reference/scale_x_continuous.md),
  …) the bins are equal on that axis, matching ggplot2’s numbers, and
  `x = after_stat(density)` draws densities. Under
  [`coord_polar()`](https://r-vellum.github.io/vellumplot/reference/coord_polar.md)
  a horizontal histogram is a radial chart, as in ggplot2. A new
  `orientation` argument forces either direction. Before, a histogram of
  `y` warned and drew nothing.
  [`mark_text()`](https://r-vellum.github.io/vellumplot/reference/mark_text.md)
  and
  [`mark_label()`](https://r-vellum.github.io/vellumplot/reference/mark_text.md)
  take a new `stat = "count"`, as `geom_text(stat = "count")`, so
  `label = after_stat(count)` writes each bar’s count on it, vertical or
  horizontal.
  [`spec_to_vegalite()`](https://r-vellum.github.io/vellumplot/reference/spec_to_vegalite.md)
  exports a horizontal histogram with its bins on y and its counts on x,
  and
  [`spec_schema()`](https://r-vellum.github.io/vellumplot/reference/spec_schema.md)
  lists `orientation` and the text `stat` (VP-226).

- [`mark_bar()`](https://r-vellum.github.io/vellumplot/reference/mark_point.md)
  draws horizontal bars when `y` holds the categories, with the
  orientation inferred as in ggplot2: `mark_bar(y = class)` counts rows
  per `y` category, and `mark_bar(x = n, y = class)` draws bars of
  length `n` along a discrete `y` (a numeric or date `x`). Stacking,
  `position = "fill"`, `"dodge"` and `"dodge2"` run along y in ggplot2’s
  order, the zero baseline and the “count” title move to the x axis, and
  under
  [`coord_polar()`](https://r-vellum.github.io/vellumplot/reference/coord_polar.md)
  they draw radial bars. A new `orientation` argument forces either
  direction.
  [`coord_flip()`](https://r-vellum.github.io/vellumplot/reference/coord_cartesian.md)
  still works (VP-207).

- Boundary labels of
  [`guide_coloursteps()`](https://r-vellum.github.io/vellumplot/reference/guides.md)
  and
  [`guide_bins()`](https://r-vellum.github.io/vellumplot/reference/guide_bins.md)
  from a labelling function that returns plotmath, such as
  [`scales::label_math()`](https://scales.r-lib.org/reference/label_parse.html),
  are typeset (“10” with a raised exponent) instead of pasted as text.
  The class labels of the plain binned legend stay text (VP-231).

- [`mark_density()`](https://r-vellum.github.io/vellumplot/reference/mark_tile.md)
  takes a `bw`, as ggplot2’s `geom_density()` does: a positive number or
  the name of a bandwidth rule (`"nrd0"`, the default, `"nrd"`, `"ucv"`,
  `"bcv"`, `"sj"`, `"sj-ste"`, `"sj-dpi"`). Before, `bw` fell into `...`
  as an unused setting and had no effect (VP-233).

- `weight` now weights
  [`mark_bin2d()`](https://r-vellum.github.io/vellumplot/reference/mark_tile.md)
  and
  [`mark_hex()`](https://r-vellum.github.io/vellumplot/reference/mark_tile.md)
  counts, the fits of
  [`mark_smooth()`](https://r-vellum.github.io/vellumplot/reference/mark_histogram.md)
  (every method) and
  [`mark_quantile()`](https://r-vellum.github.io/vellumplot/reference/mark_quantile.md),
  the steps of
  [`mark_ecdf()`](https://r-vellum.github.io/vellumplot/reference/mark_ecdf.md),
  the counts of
  [`mark_count()`](https://r-vellum.github.io/vellumplot/reference/mark_count.md)
  and the quartiles of
  [`mark_boxplot()`](https://r-vellum.github.io/vellumplot/reference/mark_boxplot.md)
  (a weighted
  [`quantreg::rq()`](https://rdrr.io/pkg/quantreg/man/rq.html) fit, as
  ggplot2’s), matching ggplot2’s numbers. A group whose weights a fit or
  quartile cannot use (all 0, or negative), or whose values a `bw` rule
  cannot work with (all equal), is skipped with a warning naming the
  cause, and the other groups are drawn. A layer given a `weight` it
  does not use warns once when it is added,
  “[`mark_point()`](https://r-vellum.github.io/vellumplot/reference/mark_point.md)
  ignores weight”, where it was dropped silently;
  [`mark_violin()`](https://r-vellum.github.io/vellumplot/reference/mark_violin.md),
  [`mark_dotplot()`](https://r-vellum.github.io/vellumplot/reference/mark_violin.md)
  and
  [`mark_ellipse()`](https://r-vellum.github.io/vellumplot/reference/mark_ellipse.md),
  which ggplot2 weights, say they do not support it yet (VP-234).

- [`plot_lint()`](https://r-vellum.github.io/vellumplot/reference/plot_lint.md)
  (and
  [`vellum::vl_lint()`](https://r-vellum.github.io/vellum/reference/vl_lint.html))
  now report the grammar rules on compositions and tables.
  `single_level_scale` and `legend_overflow` fired on each plot alone
  but vanished once it was composed: `hconcat(one, lots)` reported only
  the geometric rules. Each cell is linted, its name in the finding’s
  node (`cell-2/scale:color`), so `exclude = "cell-2/scale:color"`
  accepts one cell’s finding; a finding several cells share is reported
  once, as `scale:color`, its message naming the cells. Under
  `guides = "collect"` `legend_overflow` also judges the collected
  legend as a whole (node `legend`). Insets and plots drawn as marks are
  not linted, as in a lone plot (VP-254,
  [\#147](https://github.com/r-vellum/vellumplot/issues/147)).

- Faceted plots now align in a composition when their panel grids line
  up: the cells in a composition row have as many panel rows, and those
  in a composition column as many panel columns.
  `vconcat(p |> facet_wrap(~am), q |> facet_wrap(~vs))` shares its panel
  columns across the two cells, where it took the cell-by-cell layout.
  Cells whose panel counts differ, and aspect-locked cells
  ([`coord_polar()`](https://r-vellum.github.io/vellumplot/reference/coord_polar.md),
  [`coord_sf()`](https://r-vellum.github.io/vellumplot/reference/coord_sf.md),
  [`coord_fixed()`](https://r-vellum.github.io/vellumplot/reference/coord_cartesian.md),
  a theme `aspect.ratio`), still take the cell-by-cell layout. A newly
  aligned composition’s cells draw into the shared grid, so they no
  longer have their own `cell-<k>-plot` and `cell-<k>-plot-background`
  viewports, and their axis viewports are numbered by the shared grid’s
  tracks (`cell-1-axis-y-7` rather than `cell-1-axis-y-2`) (R-19).

- [`scale_size()`](https://r-vellum.github.io/vellumplot/reference/scale_size.md),
  [`scale_size_area()`](https://r-vellum.github.io/vellumplot/reference/scale_size.md),
  [`scale_radius()`](https://r-vellum.github.io/vellumplot/reference/scale_size.md),
  [`scale_alpha()`](https://r-vellum.github.io/vellumplot/reference/scale_alpha.md)
  and
  [`scale_linewidth()`](https://r-vellum.github.io/vellumplot/reference/scale_linewidth.md)
  take `labels`, as in ggplot2: a vector (or factor) with one label per
  break, or a labelling function of the breaks such as
  [`scales::label_comma()`](https://scales.r-lib.org/reference/label_number.html).
  A missing label from a labelling function is drawn blank, as in
  ggplot2 (VP-211).

- The binned colour scales (`scale_*_binned()`, `scale_*_steps()` and
  the other ggplot2-named binned scales) and
  [`scale_size_binned()`](https://r-vellum.github.io/vellumplot/reference/scale_size.md)
  take a labelling function for `labels`. It is applied to the class
  boundaries, and each class is labelled with its formatted interval, so
  `labels = scales::label_comma()` gives `"(10,000, 15,000]"`. A stepped
  colour bar
  ([`guide_coloursteps()`](https://r-vellum.github.io/vellumplot/reference/guides.md))
  and a bins legend
  ([`guide_bins()`](https://r-vellum.github.io/vellumplot/reference/guide_bins.md))
  label their boundaries with it too. Before, a function was refused
  (VP-216).

### Performance

- Histogram and frequency polygon binning counts its bins with one
  [`tabulate()`](https://rdrr.io/r/base/tabulate.html) over bin and
  group codes, and finds each row’s bin without
  [`cut()`](https://rdrr.io/r/base/cut.html)’s checks, instead of
  building factors and a [`table()`](https://rdrr.io/r/base/table.html).
  The stat of a 20-million-row histogram runs in about 0.7 s instead of
  1.3 s (1 million rows: 0.03 s instead of 0.07 s); output is unchanged
  (VP-256, GitHub vellumplot#4).

- A plot that leaves out rows to fit its box (VP-197) is laid out once
  more, not once per row: the rows that go are decided over the measured
  track sizes, and text is measured once per compile, so laying the plot
  out again measures nothing anew. A plot with two small titled plots
  drawn as marks compiles in about 0.18 s, from 0.22 s (as fast as
  before plots drawn as marks were laid out on their box), and a short
  titled plot that leaves out four rows in 0.08 s, from 0.14 s (VP-270).

- Compiling a plot with long or wrapped tick labels is faster: text
  widths and heights, and the boxes of the end tick labels the spacer
  solve measures on every pass, are now cached for the length of one
  compile. A faceted plot with wrapped strip and tick labels compiles
  about 45% faster. Output is unchanged, and the cache starts empty at
  every compile, so a font registered or a theme changed between
  compiles is measured anew (VP-219).

### Bug fixes

- Partial limits on a reversed or transformed axis are filled in the
  transformed space, as ggplot2 fills them:
  `scale_x_reverse(limits = c(40, NA))` reaches down to the smallest
  value instead of up to the largest (it trained 30 to 40 for data from
  5 to 30), and the axis is drawn reversed. The rows its default `oob`
  censors are those past 40 (VP-335).

- [`mark_dotplot()`](https://r-vellum.github.io/vellumplot/reference/mark_violin.md)’s
  default bin width is a 30th of the panel’s scale range, as in ggplot2,
  not of the layer’s own data range: another layer or the scale’s
  `limits` widen it (VP-332).

- [`mark_hex()`](https://r-vellum.github.io/vellumplot/reference/mark_tile.md)
  sizes its cells from the panel’s scale range, as ggplot2 does from
  `scale$dimension()`; the lattice stays vellumplot’s own (VP-333).

- A marginal histogram (`add_marginal(type = "histogram")`) bins over
  the panel’s scale range, so its bins line up with the panel’s axis and
  its own histograms; it binned over its own values (VP-334).

- A bar, tile or rect with a missing bound is left out; it was written
  to the SVG with `NaN` coordinates.

- An independent composition no longer leaves out its figure title or
  other bands because a nested composition that collects its legend
  looked too short: its cells were measured with the legends they give
  up (VP-364).

- Aspect-locked cells (or keyframes) that skip their drops say so in one
  warning, not one per cell (VP-363). An aligned composition passes the
  skipped directions to its warning too, though its cells are never
  aspect-locked (they take the independent layout).

- The overrun warning of a composition with insets (or plots drawn as
  marks) lists each box’s left-out rows together, the cells’ then the
  inset’s, instead of interleaving them in collection order (VP-274).

- Y tick labels that thin away on panels too short for them make the
  overrun warning say “Not enough height”, and x tick labels on panels
  too narrow “Not enough width”, whatever track they give back; the
  header read “room” or the wrong direction before (VP-279).

- A polar inset whose box leaves its panel no room at all warns that it
  has almost no room and leaves out its angle and radius labels; it was
  drawn as an empty box without a word (VP-341).

- An aligned composition’s facet_wrap cell draws the axis it moves under
  an incomplete column’s last panel in the merged x-label row’s height,
  not its own (VP-271).

- A histogram or frequency polygon on a transformed count axis
  ([`scale_y_log10()`](https://r-vellum.github.io/vellumplot/reference/scale_x_continuous.md),
  [`scale_y_sqrt()`](https://r-vellum.github.io/vellumplot/reference/scale_x_continuous.md))
  draws: laying out its bins failed with “non-numeric argument to
  mathematical function” (found with VP-326).

- Text set with `element_text(lineheight = )` is measured at that line
  pitch. Layout measured every multi-line label at vellum’s default 1.2
  whatever the theme said, so a two-line strip or title with
  `lineheight = 2` got a band too short for the lines it drew, and one
  with `lineheight = 0.9` a band with empty space (VP-337).

- A manual palette named by level
  (`scale_fill_manual(values = c(c = "red", a = "blue", b = "green"))`)
  and labels named by break keep their names through
  [`as_spec()`](https://r-vellum.github.io/vellumplot/reference/as_spec.md)
  /
  [`spec_to_json()`](https://r-vellum.github.io/vellumplot/reference/spec_to_json.md):
  they are written as a JSON object (an unnamed palette is still an
  array). The names were dropped, so
  [`from_spec()`](https://r-vellum.github.io/vellumplot/reference/as_spec.md)
  paired the colours with the levels by position and the plot changed. A
  colour palette or labels with only some values named, or a repeated
  name, are refused by slot; a partly named shape, size, alpha or
  linetype palette, which is used by position, is written as an array.
  [`spec_to_vegalite()`](https://r-vellum.github.io/vellumplot/reference/spec_to_vegalite.md)
  writes a named palette’s levels (or the scale’s limits) as the scale
  domain, with grey50 for a level that has no colour (VP-330).

- [`pattern_hatch()`](https://r-vellum.github.io/vellumplot/reference/pattern_hatch.md)
  is a constant fill, as the other pattern constructors are:
  `mark_bar(fill = pattern_hatch())` and `fill = h` with
  `h <- pattern_hatch()` paint every bar with the hatch, and the fill
  round-trips through
  [`as_spec()`](https://r-vellum.github.io/vellumplot/reference/as_spec.md).
  Both were mapped as data: a counting bar aborted with a length error,
  and a bar with `y` drew a legend of the hatch’s settings (VP-331).

- [`mark_histogram()`](https://r-vellum.github.io/vellumplot/reference/mark_histogram.md)
  and
  [`mark_freqpoly()`](https://r-vellum.github.io/vellumplot/reference/mark_histogram.md)
  with `bins` and a `boundary` that puts an end of the range on a bin
  edge make bins of width range / `bins`, as ggplot2’s
  `bin_breaks_bins()` does, not range / (`bins` - 1):
  `bins = 5, boundary = 0` on values from 0 to 10 gives ggplot2’s five
  bins 2 wide, not four 2.5 wide. A range too narrow to split is now
  found by
  [`scales::zero_range()`](https://scales.r-lib.org/reference/zero_range.html),
  as in ggplot2, rather than by an exact zero width, so a range that
  differs only by rounding error gets one bin 0.1 wide (VP-319).

- On an interactive plot, the marks of a binned colour or fill scale
  ([`scale_color_binned()`](https://r-vellum.github.io/vellumplot/reference/scale_fill_binned.md),
  `scale_*_steps()`, `scale_*_fermenter()`) now carry the legend key of
  the class they are painted in, so hovering, hiding or isolating a
  binned legend key in vellumwidget reaches its marks; before, the keys
  were tagged but no mark joined them. A mark is binned by the scale’s
  own boundaries, so it joins the key of its colour under
  `reverse = TRUE`, `show.limits` and the open-ended “≤ 100” / “\> 300”
  labels alike. A missing value joins the NA key where the legend draws
  one; a value with no class and no NA key to join (censored by
  `oob = "censor"`, or under
  [`guide_bins()`](https://r-vellum.github.io/vellumplot/reference/guide_bins.md))
  is left out of the series. The segments of a
  [`guide_coloursteps()`](https://r-vellum.github.io/vellumplot/reference/guides.md)
  bar are keyed the same way. A binned fill legend beside a separate
  colour legend keys its own series (`fill:<class>`), as a discrete one
  does, and a discrete fill legend beside a binned colour legend now
  keys `fill:<level>` where it keyed `color:<level>` (VP-255,
  [\#26](https://github.com/r-vellum/vellumplot/issues/26)).

- [`as_spec()`](https://r-vellum.github.io/vellumplot/reference/as_spec.md)
  and
  [`spec_to_json()`](https://r-vellum.github.io/vellumplot/reference/spec_to_json.md)
  now write a pattern fill from
  [`pattern_stripe()`](https://r-vellum.github.io/vellumplot/reference/patterns.md),
  [`pattern_crosshatch()`](https://r-vellum.github.io/vellumplot/reference/patterns.md),
  [`pattern_grid()`](https://r-vellum.github.io/vellumplot/reference/patterns.md),
  [`pattern_dot()`](https://r-vellum.github.io/vellumplot/reference/patterns.md),
  [`pattern_checker()`](https://r-vellum.github.io/vellumplot/reference/patterns.md)
  or
  [`pattern_hatch()`](https://r-vellum.github.io/vellumplot/reference/pattern_hatch.md),
  as a constant `fill` or in `scale_pattern(values =)`, as its
  constructor and arguments
  (`{".pattern": {"type": "stripe", "angle": 45, ...}}`), and
  [`from_spec()`](https://r-vellum.github.io/vellumplot/reference/as_spec.md)
  rebuilds the same pattern, so the plot renders identically after a
  round trip. They used to stop with “Cannot serialize params\$fill”. A
  pattern built with
  [`vellum::vl_pattern()`](https://r-vellum.github.io/vellum/reference/vl_pattern.html)
  directly, or edited after it was built, is still refused, naming its
  slot. The JSON Schema describes the pattern record, and
  [`spec_to_vegalite()`](https://r-vellum.github.io/vellumplot/reference/spec_to_vegalite.md)
  leaves a pattern fill out with its “dropped” note (VP-261).

- Text, labels and points with `position = "stack"`, `"fill"`, `"dodge"`
  or `"dodge2"` along a discrete `y` with a numeric `x` now stack along
  x and dodge along y, as in ggplot2, so they sit on the horizontal bars
  they annotate. A stacked label drew every text at x = 0 with a
  coercion warning, and a dodged one at the category centre.
  [`position_jitterdodge()`](https://r-vellum.github.io/vellumplot/reference/position.md)
  follows the same rule, so jittered points dodge along a horizontal box
  plot.
  [`mark_crossbar()`](https://r-vellum.github.io/vellumplot/reference/mark_boxplot.md)
  with an `xmin`/`xmax` range and no `ymin`/`ymax` draws horizontal
  boxes and dodges along y, as `geom_crossbar(orientation = "y")`; it
  drew flat boxes dodged along x (VP-293).

- A histogram or frequency polygon on a reversed axis
  ([`scale_x_reverse()`](https://r-vellum.github.io/vellumplot/reference/scale_x_continuous.md))
  now bins on the reversed axis, as ggplot2 does: `center`, `boundary`
  and `bins` give ggplot2’s edges (`binwidth = 5, center = 1` on 1 to 20
  bins at 1.5, 6.5, …, where it binned at -1.5, 3.5, …), and `breaks`
  stay in data units (VP-217).

- `labels = waiver()` (ggplot2’s default, common in ported code) on any
  scale gave “Got 0 labels for N breaks”; it now means the default
  labels (VP-228). On
  [`dup_axis()`](https://r-vellum.github.io/vellumplot/reference/sec_axis.md)
  an explicit `labels = waiver()` formats the breaks afresh, while
  leaving `labels` out repeats the primary axis’s labels, as ggplot2’s
  `derive()` does.

- The plain-text reading of plotmath (alt text, tooltips, the widget
  payload) keeps the meaning of common functions and symbols: `sqrt(x)`
  reads “√x”, `bar(x)` “x̄”, `hat(beta)` “β̂”, `f(x)` “f(x)”, `degree*C`
  “°C”, `a ~~ b` “a b”, `infinity` “∞” and `x %+-% y` “x ± y”. They read
  “x”, “x”, “β”, “x”, “degreeC”, “a ~b”, “infinity” and “x %+-% y”
  (VP-230).

- A horizontal
  [`guide_coloursteps()`](https://r-vellum.github.io/vellumplot/reference/guides.md)
  centres its end labels on the bar ends, as the vertical bar does,
  instead of pulling them in over the bar where a wide label crowded its
  neighbour (“30,000 35,000”). A `barwidth` too short for every label
  drops the ones that would overlap, keeping the ends (VP-227).

- A complete theme on a sparkline (`theme_bw(vsparkline(x))`) keeps the
  sparkline’s own margin: the theme’s 5.5 mm margin squeezed the few mm
  box and clipped the end dots. `theme(plot.margin =)` still sets one
  (VP-241).

- The error for a secondary axis under an unsupported coord names that
  coord
  ([`coord_flip()`](https://r-vellum.github.io/vellumplot/reference/coord_cartesian.md),
  [`coord_polar()`](https://r-vellum.github.io/vellumplot/reference/coord_polar.md)
  /
  [`coord_radial()`](https://r-vellum.github.io/vellumplot/reference/coord_polar.md),
  [`coord_trans()`](https://r-vellum.github.io/vellumplot/reference/coord_trans.md),
  or a map) and says that
  [`coord_cartesian()`](https://r-vellum.github.io/vellumplot/reference/coord_cartesian.md)
  and
  [`coord_fixed()`](https://r-vellum.github.io/vellumplot/reference/coord_cartesian.md)
  take one; it said that only the default Cartesian coord was supported
  (VP-263).

- Under
  [`theme_sketch()`](https://r-vellum.github.io/vellumplot/reference/theme_sketch.md)
  the top and right marginals of
  [`add_marginal()`](https://r-vellum.github.io/vellumplot/reference/add_marginal.md)
  draw with different seeds, so their wobble is no longer the same
  (VP-264).

- Degenerate stats and transforms give one message per cause. An
  all-zero histogram on a log axis warns only “Removed 3 rows containing
  non-finite values”, without a second “needs at least one finite value”
  (also for
  [`mark_bin2d()`](https://r-vellum.github.io/vellumplot/reference/mark_tile.md),
  [`mark_hex()`](https://r-vellum.github.io/vellumplot/reference/mark_tile.md)
  and
  [`mark_ecdf()`](https://r-vellum.github.io/vellumplot/reference/mark_ecdf.md));
  a grouped density whose every group is skipped warns once per group,
  without a closing “needs at least 2 finite points”. A position whose
  values all overflow the scale transform (`x = 800` under
  [`scales::transform_exp()`](https://scales.r-lib.org/reference/transform_exp.html))
  says “800 maps to infinity” instead of aborting on the range “NaN and
  -0.69” (also for a histogram binning on that axis), and a single value
  left by such a transform (`700` beside `800`, or `709.5` alone) gets
  an axis around it instead of five ticks all labelled “700” (VP-235).

- `tooltip = after_stat(count)` (any
  [`after_stat()`](https://r-vellum.github.io/vellumplot/reference/after_stat.md)
  in `tooltip`, `data_id`, `hover_group`, `hover_color` or
  `selected_color`) is evaluated against the stat’s output, one value
  per bar, bin or curve, like an
  [`after_stat()`](https://r-vellum.github.io/vellumplot/reference/after_stat.md)
  aesthetic. It errored “object ‘count’ not found”.
  [`mark_boxplot()`](https://r-vellum.github.io/vellumplot/reference/mark_boxplot.md),
  [`mark_violin()`](https://r-vellum.github.io/vellumplot/reference/mark_violin.md),
  [`mark_ridgeline()`](https://r-vellum.github.io/vellumplot/reference/mark_violin.md)
  and
  [`mark_halfeye()`](https://r-vellum.github.io/vellumplot/reference/mark_halfeye.md),
  which compute their summaries while drawing, say they do not support
  [`after_stat()`](https://r-vellum.github.io/vellumplot/reference/after_stat.md)
  yet (VP-236).

- A plot too narrow for its panels now leaves out optional columns, as a
  plot too short leaves out rows: the secondary y axis, the y-axis
  title, the y tick labels and then the legends beside the panels, until
  the panels are 5 mm wide, with one warning (“Not enough width for the
  panels”). Before, the panels were squeezed to nothing. A plot too
  short now also leaves out its legends above or below the panels, after
  its x tick labels, where it kept them and left its panels no room.
  This applies to a lone plot, the cells of an
  [`hconcat()`](https://r-vellum.github.io/vellumplot/reference/concat.md)
  /
  [`vconcat()`](https://r-vellum.github.io/vellumplot/reference/concat.md)
  composition (which give up a column or row together) or of a
  cell-by-cell layout, an inset, a plot drawn as a mark and a table’s
  sparklines (VP-239).

- A composition laid out cell by cell (a `design =`, or cells that
  cannot align) too short for its panels now leaves out its own caption,
  subtitle and title first, and only then the cells’ rows, as an aligned
  composition does. Before, its cells gave up their x-axis titles and
  tick labels while the figure kept its title (VP-240).

- Tick labels thinned on a squeezed panel now stay inside the room
  beside their panel: an end label that would reach into the
  neighbouring panel or composition cell is left out, where before it
  overprinted the neighbour’s labels (VP-237). The labels of a secondary
  axis now thin like the primary ones (VP-249), and long x labels a
  composition keeps on one line (its page too short to wrap them) now
  thin rather than overprint, in nested compositions and on secondary
  axes too (VP-258). When no label of an axis fits beside its panel, its
  label row is left out like the other rows a small plot gives up, and
  the warning names it, rather than keep an empty row.

- A collected composition legend taller than the room beside the cells
  (the figure’s height less its title, subtitle, caption and the cells’
  own rows above and below their panels) now wraps into more columns, as
  a plot’s own legend does, instead of running past the cells into the
  caption or off the figure (VP-265).

- A composition cell with a marginal
  ([`add_marginal()`](https://r-vellum.github.io/vellumplot/reference/add_marginal.md))
  now wraps its long x tick labels as the same plot does on its own;
  before, a cell with a right marginal never wrapped them (VP-266).

- In a
  [`facet_wrap()`](https://r-vellum.github.io/vellumplot/reference/facet_wrap.md)
  whose last row is not full, the x axis of a column that ends a row
  early is now drawn under its last panel, not at the bottom of the grid
  across the empty slot (VP-268).

- The warning for an inset, a plot drawn as a mark or a table’s
  sparkline that left out rows now says which: “left out the inset
  title”, “mark plot x-axis title”, “sparkline x tick labels”, and how
  to keep them: make the inset larger, the mark’s `width` / `height`
  larger, or the table’s `row_height` or `spark_width`. Before, it
  advised making “the plot (or its composition cell) taller”, and an
  inset’s dropped title merged into a composition’s warning as “title”,
  which read like the figure’s (VP-267).

- A
  [`coord_fixed()`](https://r-vellum.github.io/vellumplot/reference/coord_cartesian.md)
  inset whose axes and titles alone are wider or taller than its box (an
  extreme aspect on a small box) now shrinks its box the other way to
  them, rather than keep its whole box around a panel it cannot show. On
  a very wide (or tall) aspect the y (or x) tick labels the sliver of a
  panel cannot show are left out with their row, so the box shrinks
  further and the axis title sits by the panel (VP-269).

- An inset is now laid out on its own box.
  `inset(p, q, left = .6, bottom = .6, right = .95, top = .8)` with a
  titled `q` drew a collapsed inset, its panel a sliver under
  overlapping text: the inset was laid out on its own page and squeezed
  into the box. On a box too small for its title, axis titles or tick
  labels the inset now leaves them out and warns, as a plot on a small
  page does (VP-238).

- A plot drawn as a mark (`annotate("grob", grob = <plot>)`) and a
  table’s sparklines are laid out on their own box too, so a plot in a
  small box leaves out what does not fit (with one warning for a table),
  and one in a larger box than its own page keeps it (R-19).

- [`add_marginal()`](https://r-vellum.github.io/vellumplot/reference/add_marginal.md)
  now draws in an aligned composition: `hconcat(p |> add_marginal(), q)`
  drew no marginals and gave no error, while the cell-by-cell layout
  drew them. The marginal row and column are tracks of the composition’s
  grid like any other, so the cell’s neighbours keep their panels
  aligned with its panel (VP-245).

- An independent composition that collects its legends now decides which
  ones from the plan each cell is drawn from. A faceted cell whose
  per-panel legends would squeeze its panels on its box collects them
  into its own legend (VP-59); that legend stayed in the cell, beside
  the composition’s collected one, and now joins the collected legend,
  also when only the box left after the collected legend’s share
  squeezes them. A single-panel cell’s
  `guide_legend(position = "panel")` legend joins it too, where it
  stayed in the cell (R-19).

- An aligned composition cell now draws everything a lone plot draws:
  [`coord_trans()`](https://r-vellum.github.io/vellumplot/reference/coord_trans.md)
  (the cell was drawn on linear scales),
  [`theme_sketch()`](https://r-vellum.github.io/vellumplot/reference/theme_sketch.md)
  (its panel background was drawn crisp) and
  [`set_mask()`](https://r-vellum.github.io/vellumplot/reference/clip.md)
  /
  [`clip_to()`](https://r-vellum.github.io/vellumplot/reference/clip.md)
  (the mask was ignored). `hconcat(p |> coord_trans(y = "log10"), q)`
  gives the log axis `p` has on its own (R-19).

- An aligned cell with marginals centres its own legend on its panel and
  top marginal, as a lone plot with marginals does, rather than on its
  panel alone (R-19).

- A composition that puts a top marginal and a secondary x axis in one
  row, or a right marginal and a secondary y axis in one column, takes
  the cell-by-cell layout: on the shared grid one cell’s secondary axis
  or marginal would sit a track away from its panel (R-19).

- In an aligned composition, a cell drawn with a plot inside it
  (`annotate("grob", grob = <plot>)`) now draws that plot as a lone plot
  does: unclipped over the panel, its own panel pannable. Before, the
  inner plot was clipped to the cell’s panel, and in vellumwidget the
  cell could not be zoomed and a legend click selected only one element
  (R-19).

- The
  [`add_marginal()`](https://r-vellum.github.io/vellumplot/reference/add_marginal.md)
  curves and bars no longer take the keys of the plot’s last layer. On
  an interactive plot, a density curve carried one key of the main
  layer’s data (a car’s name with `data_id = model`), and the bars of
  `add_marginal(type = "histogram")` carried a car’s name each, so
  clicking a bar selected an unrelated car; whether the marginals had
  keys at all depended on the layer order. A marginal shows a
  distribution, not rows of the data, so its marks now carry no keys,
  tooltips or other element metadata, in a static or animated plot
  alike; in an animation a marginal curve now tweens as one unkeyed path
  instead of cross-fading keyed copies of it. Under
  [`theme_sketch()`](https://r-vellum.github.io/vellumplot/reference/theme_sketch.md)
  the marginals take a hand-drawn seed of their own instead of the last
  layer’s, so their wobble changes (VP-262).

- A secondary axis
  ([`sec_axis()`](https://r-vellum.github.io/vellumplot/reference/sec_axis.md),
  [`dup_axis()`](https://r-vellum.github.io/vellumplot/reference/sec_axis.md))
  on a map
  ([`coord_sf()`](https://r-vellum.github.io/vellumplot/reference/coord_sf.md),
  or a plot with an sf layer, under any coordinate system) is now an
  error, as it is under
  [`coord_flip()`](https://r-vellum.github.io/vellumplot/reference/coord_cartesian.md)
  and
  [`coord_polar()`](https://r-vellum.github.io/vellumplot/reference/coord_polar.md).
  It was drawn in the map’s degree space, and under a projected CRS
  (`coord_sf(crs = 3857)`)
  [`dup_axis()`](https://r-vellum.github.io/vellumplot/reference/sec_axis.md)
  labelled metres (VP-259).

- Compiling a plot, composition or table no longer leaves its per-plot
  draw state behind: the page size, the plot’s name scope and the rest
  now go back to what they were before the compile. They kept the last
  compile’s values, so code reading them afterwards depended on what ran
  before (VP-242).

- A plot compiled while another compile runs (for example by a scale’s
  `labels` function or a custom stat that calls
  [`vellum::as_vellum_scene()`](https://r-vellum.github.io/vellum/reference/as_vellum_scene.html)
  or
  [`render_plot()`](https://r-vellum.github.io/vellumplot/reference/render_plot.md))
  no longer disturbs the outer compile. Its provenance entries leaked
  into the outer scene’s `vellumplot_provenance` table, the outer grob
  ids shifted, and entries the outer compile had already recorded were
  wiped. It also took on an outer animation’s keys, it cleared the node
  glyphs where the outer plot’s repelled labels stop their leaders, and
  its “Not enough height” warnings joined the outer compile’s single
  warning; it now warns on its own. Each compile now keeps its own
  state, and the nested scene keeps its own provenance. Likewise, a plot
  drawn as a mark no longer starts with its host layer’s state: the
  graticule labels of a
  [`coord_sf()`](https://r-vellum.github.io/vellumplot/reference/coord_sf.md)
  plot drawn as a mark were recorded in the provenance table as grobs of
  the host’s layer, with its `data-vellum-id` (R-17).

- `weight` is now respected by
  [`mark_histogram()`](https://r-vellum.github.io/vellumplot/reference/mark_histogram.md),
  [`mark_freqpoly()`](https://r-vellum.github.io/vellumplot/reference/mark_histogram.md),
  [`mark_bar()`](https://r-vellum.github.io/vellumplot/reference/mark_point.md)’s
  count and
  [`mark_density()`](https://r-vellum.github.io/vellumplot/reference/mark_tile.md),
  as in ggplot2: each row counts its weight (a missing weight counts as
  0), and a density normalises each group’s weights to sum to 1. An
  infinite or `NaN` weight is an error; a density with a negative weight
  is dropped with a warning, as ggplot2’s fails, and a group whose
  weights sum to 0 is skipped with a message. Before, the weight was
  ignored, so `weight = n` gave counts of rows. A weight feeds the
  statistic only: it trains no scale and draws no legend (VP-215).

- Rows outside a histogram’s or frequency polygon’s explicit `breaks`
  now join the “Removed n rows” warning (“values outside the bin
  breaks”), and
  [`spec_diagnose()`](https://r-vellum.github.io/vellumplot/reference/spec_diagnose.md)
  counts them in its `stat` column. They were left out silently, as
  ggplot2 still does (VP-214).

- A statistic’s “Removed n rows containing non-finite values” warning is
  now part of its layer’s one “Removed n rows” warning, summed over the
  facet panels: a faceted histogram on a log axis warned once per panel,
  and twice more when it also had missing values. The warning keeps the
  class `vellumplot_nonfinite_rows` (alongside
  `vellumplot_missing_rows`) and now names the layer (VP-213).

- The window of an axis with no range to train (no value it can show, or
  a single value) is now one unit wide in the transform’s space instead
  of in data units. A log or sqrt axis with no value it can show, or a
  single value below 0.5, draws an empty panel instead of aborting with
  “Range -0.5 and 0.5 is not valid”, and every single-value log, sqrt or
  symlog axis changes: one value of 100 on a log axis spans 10^1.5 to
  10^2.5 (was 99.5 to 100.5). Linear, reversed and date axes are
  unchanged (VP-210).

- Lines, paths, steps and areas now remove rows outside a discrete
  axis’s `limits` the way points and bars do: the rows count into the
  “Removed n rows” warning and
  [`spec_diagnose()`](https://r-vellum.github.io/vellumplot/reference/spec_diagnose.md),
  train no other scale (a y range no longer stretches to a hidden
  category’s value), and a path in data order breaks there. Before, they
  were left out silently (VP-209).

- Scale labels given as plotmath are now typeset as math, through the
  same conversion as plotmath scale names (`^`, `[]`, `*`, `%*%`, Greek
  letters, [`paste()`](https://rdrr.io/r/base/paste.html) and the rest
  of what
  [`plotmath()`](https://r-vellum.github.io/vellumplot/reference/tex.md)
  reads). That covers a labelling function returning an expression
  ([`scales::label_math()`](https://scales.r-lib.org/reference/label_parse.html),
  `function(l) parse(text = l)`) on continuous, discrete and legend
  scales, and a literal
  [`expression()`](https://rdrr.io/r/base/expression.html) vector (or
  one named by level) as `labels` of the continuous, discrete position,
  manual, hue, shape and size / alpha scales; the discrete and manual
  scales used to refuse an
  [`expression()`](https://rdrr.io/r/base/expression.html). Before,
  plotmath labels were drawn as their source text, such as `10^15`. An
  element
  [`plotmath()`](https://r-vellum.github.io/vellumplot/reference/tex.md)
  cannot typeset falls back to its deparsed text, the widget payload and
  alt text carry the plain reading (`"10^10"`), and that reading now
  writes `%*%` as a times sign. Binned scales show plotmath class
  boundaries as their plain reading (VP-218).

- Binned class labels no longer switch to scientific notation for round
  numbers: a class from 10000 to 15000 reads `"(10000, 15000]"`, not
  `"(1e+04, 1.5e+04]"`; very large and very small boundaries still use
  it. Boundaries given as `breaks` are now labelled exactly in the class
  labels, the stepped colour bar and the bins legend
  (`"(3.075, 3.695]"`; the stepped bar used to round them to three
  digits, so a value of 3.697 seemed to fall in the wrong class).
  Computed boundaries (quantile, nice, data range) keep their compact
  formats (VP-216).

- A missing (`NA`) entry in a `labels` vector, or from a labelling
  function, is now drawn blank, as in ggplot2, rather than as `"NA"`.

- A composition nested in another one is now laid out on its cell’s
  size, as a plot in a cell is (VP-195). Before, its long x labels never
  wrapped, it got no room for end tick labels at the figure’s edge, and
  the labels of a squeezed panel did not thin (VP-189). A nested faceted
  or otherwise independent composition was laid out on its plots’ own
  sizes, so its panels could collapse in a small cell.

- Wrapped x tick labels may now take at most half of the plot’s height
  (or, in a composition, half of their row’s share of it). Above that,
  they stay on one line and thin when they collide, instead of squeezing
  the panels to slivers. Plots whose wrapped labels fit under that limit
  are unchanged (VP-195).

- When a plot’s fixed rows (title bands, axis rows, strips, legends)
  leave its panels less than 5 mm of height, the plot now gives up
  optional rows until the panels get that much, and warns once,
  suggesting a taller plot. Before, the panels collapsed and the x axis
  and caption fell off the page. First, long x tick labels stop wrapping
  (they go back to one line and thin). Then the rows go in this order:
  the caption, the subtitle, the title, a secondary x axis, the x-axis
  title, and finally the x tick labels (the horizontal axis’s under
  [`coord_flip()`](https://r-vellum.github.io/vellumplot/reference/coord_cartesian.md)).
  Strips and the tag always stay. Per-panel legends above or below the
  panels are collected first, as before (VP-62). An aligned composition
  does the same: its own caption first, then its cells’ captions, and so
  on through subtitles and titles to the cells’ x-axis titles and tick
  labels. An independent composition drops its figure bands when they
  leave its cells no room, and a cell with no room left is drawn as a
  zero-size box rather than at its plot’s own size. A composition or an
  animation warns once, not once per cell or keyframe. Plots that are
  too narrow are not handled yet (VP-197).

- Aligned compositions now draw their cells’ secondary axes
  ([`sec_axis()`](https://r-vellum.github.io/vellumplot/reference/sec_axis.md),
  [`dup_axis()`](https://r-vellum.github.io/vellumplot/reference/sec_axis.md))
  and their titles, as a single plot does. Before, `hconcat(p, q)` left
  out a secondary axis of `p` without a word. The grid adds the tracks
  only in a row (top axis) or column (right axis) where some cell has
  one, sized to the largest, so the cells beside it keep their panels
  aligned; compositions without a secondary axis are unchanged. Long
  secondary x labels wrap to their cell’s panel width, and the axis
  viewports are scoped by the cell (`cell-1-axis-x2-3`,
  `cell-1-axis-title-y2`). A cell under
  [`coord_flip()`](https://r-vellum.github.io/vellumplot/reference/coord_cartesian.md),
  [`coord_trans()`](https://r-vellum.github.io/vellumplot/reference/coord_trans.md)
  or with
  [`add_marginal()`](https://r-vellum.github.io/vellumplot/reference/add_marginal.md)
  that has a secondary axis is now an error, as a single plot is
  (VP-199).

- A too-short aligned composition now gives up its cells’ secondary x
  axes before their x-axis titles, as a single plot gives up its own
  (VP-243).

- A secondary x axis whose long end label wraps no longer shrinks the
  panels: the room at the plot’s edge was measured for the label on one
  line, so a single plot (or a composition cell) reserved a wide side
  spacer it did not need. And a secondary axis’s label row or column is
  no longer sized for the primary axis’s `guide_axis(angle =)`: the
  secondary labels are drawn without it, so with `angle = 90` the top
  row was about 19 mm too tall (VP-199).

- A sparkline
  ([`vsparkline()`](https://r-vellum.github.io/vellumplot/reference/vsparkline.md))
  keeps its axes blank under any theme. A full theme put on it, such as
  `theme_bw(sp)`, used to give its few millimetres axis rows that
  squeezed the line away. The theme still sets its colours, grid and
  background, and an axis element styled with
  [`theme()`](https://r-vellum.github.io/vellumplot/reference/theme_gray.md)
  is drawn (VP-197).

- A single-plot composition nested in a collecting one, such as an
  [`inset()`](https://r-vellum.github.io/vellumplot/reference/inset.md)
  over one plot, now gives its plot’s legend up to the outer legend, as
  a nested composition of several plots does (VP-194).
  `vconcat(inset(p, q), p |> facet_wrap(~am))` drew `p`’s legend twice:
  beside the inset’s base plot and in the figure’s legend. The inset
  plot keeps its own legend, and a single-plot composition drawn on its
  own still keeps its legend in its cell (VP-205).

- [`interaction_model()`](https://r-vellum.github.io/vellumplot/reference/interaction_model.md)
  now stops with an error when one selection name is declared with
  different types or options, such as `select_point("s")` in one cell
  and `select_interval("s")` in another or in an inset. The message
  names the two cells (or inset scopes) and the option values that
  differ (`on = "click"` against `on = "hover"`). Before, the first
  declaration won and the other was dropped without a word. A selection
  registered on several cells with the same declaration is still fine,
  and a plot that declares the same selection twice now gives one
  record, as a composition does, instead of two (VP-206).

- [`spec_diagnose()`](https://r-vellum.github.io/vellumplot/reference/spec_diagnose.md)
  no longer reports rows outside a position scale’s limits as dropped
  when the scale keeps them (the default `oob`, or `"keep"`): they are
  drawn where they fall and clipped by the panel, the limits expanded,
  so they often still show, and the compile does not warn about them.
  The report now counts them in `oob` (outside the limits but drawn), as
  it counts a squished position; only a censored row counts under
  `limits`. The report and the “Removed n rows” warning now agree here
  too (VP-185).

- Statistical layers now warn about the rows
  [`spec_diagnose()`](https://r-vellum.github.io/vellumplot/reference/spec_diagnose.md)
  counts. A histogram, density, frequency polygon, ECDF, smooth or hex
  layer on a log axis with zeros (or values a censoring `oob` removes
  from a line) drew without a word while the report counted the rows;
  the layer now gives the “Removed n rows containing missing values or
  values outside the scale range” warning, as an identity layer does.
  Rows the statistic leaves out itself (an infinite value, a group too
  small for a density) keep only the statistic’s own warning, so no row
  counts twice. The warning names the constructor the layer came from
  ([`mark_histogram()`](https://r-vellum.github.io/vellumplot/reference/mark_histogram.md),
  not
  [`mark_bar()`](https://r-vellum.github.io/vellumplot/reference/mark_point.md)),
  and base R’s “NaNs produced” from mapping a negative value on a log or
  square-root axis no longer leaks out beside it (VP-186).

- The documentation of
  [`facet_wrap()`](https://r-vellum.github.io/vellumplot/reference/facet_wrap.md)
  and
  [`guide_axis()`](https://r-vellum.github.io/vellumplot/reference/guide_axis.md)
  now says when long strip and tick labels wrap: the compile decides
  from the width the plot is drawn at (its `width`, or its cell’s share
  of a composition), since a compiled scene is laid out once and cannot
  grow its strips for the size an image is later shown at. Rich labels,
  rotated row strips, `strip.clip = "off"` and strips that would take
  more than a quarter of the height never wrap (VP-187).

- Long x tick labels wrap where they collide, and in more places.
  Wrapping now engages only when two neighbouring labels actually
  overlap, so labels that fit stay on one line (before, a label wider
  than the panel width over the tick count wrapped, though it fitted, so
  a date axis wrapped “Jan 2021” but not “Jul 2021”). Each label wider
  than its room then wraps to it: its share of the distance to each
  neighbour less a 1.5 mm gap (half, or more beside a narrower
  neighbour), so wrapped labels no longer touch, and with uneven breaks
  only the crowded labels wrap. Labels that cannot break (numbers, short
  single words) no longer go through the wrapping, which did nothing for
  them. A secondary x axis (`sec.axis`) wraps its labels as the primary
  axis does; before they ran into each other. The cells of an aligned
  composition
  ([`hconcat()`](https://r-vellum.github.io/vellumplot/reference/concat.md),
  [`vconcat()`](https://r-vellum.github.io/vellumplot/reference/concat.md),
  [`concat()`](https://r-vellum.github.io/vellumplot/reference/concat.md))
  wrap theirs to their own panel width; before they never wrapped. A
  cell laid out on its own (a faceted one, say) is laid out on its
  cell’s size rather than its plot’s own `width` and `height`, which
  differ when the composition sets its size or collects a legend: its
  labels, strips and titles wrap to the cell’s width, and its legends
  and strips are capped by the cell’s height (VP-188).

- Tick labels no longer pile up on a panel squeezed too small for them,
  such as the panels of many facet rows on a short page, which strips,
  titles or a legend squeeze to nearly nothing. When the panel is less
  than a quarter of the room its labels take end to end (a y label
  counting its glyphs, not its line spacing), the ones that collide are
  left out, as `guide_axis(check.overlap = TRUE)` does (the first, the
  last, then the middle are kept), and a panel less than half a label
  tall shows none. The plot is drawn rather than warned about, since the
  labels left out could not be read anyway. Ordinary dense axes are
  drawn as before, and so are a panel’s lone label and labels
  [`guide_axis()`](https://r-vellum.github.io/vellumplot/reference/guide_axis.md)
  staggers (`n.dodge`) or turns (`angle`). The cells of an aligned
  composition thin the same way, and apply `check.overlap`, from their
  size in the figure (VP-189).

- The collected legend of a composition laid out cell by cell now sits
  `panel.spacing` from the cells, as in the aligned layout. Before, a
  top or bottom legend touched the cells (about 6 px closer than in an
  aligned composition) and a left or right legend sat a whole cell plot
  margin away (VP-183).

- A composition’s collected legend (`guides = "collect"`) now merges
  only guides that are identical, as patchwork does: the same aesthetic,
  title, levels or breaks, labels, palette (colours, sizes, shapes …),
  NA key and key glyph. A guide’s `position` does not count, since the
  collected legend sits on the composition’s side. Continuous legends
  (colour bars, size, alpha) merge only when their limits match too;
  give the scales the same `limits =` to share one legend. Before,
  guides with the same title and levels merged whatever they drew, so
  `hconcat(a, b)` with
  [`scale_color_manual()`](https://r-vellum.github.io/vellumplot/reference/scale_color_continuous.md)
  in `a` and the default palette in `b` showed one legend in `a`’s
  colours, and a point colour legend swallowed a bar fill legend of the
  same variable. Both now give two legends. A composition laid out cell
  by cell that collects two different legends no longer fails with
  “Can’t combine `..1` and `..2` ” (VP-175).

- Wrapped x tick labels no longer run into the axis title. The labels
  sat at a fixed fraction of their row’s height, so the taller the row
  grew for the wrapped lines, the further the labels moved from the
  panel and the more their last line overlapped the title. They now hang
  from the panel edge where unwrapped labels would sit, and the row’s
  slack stays below them (VP-176).

- A plain facet strip label wider than its strip now wraps to the
  strip’s width, and the strip grows to fit its lines; before it was
  clipped at the strip’s edge. Wrap and column strips wrap; rotated row
  strips do not. An overlong word is hyphenated as a wrapped tick
  label’s is. It needs the plot’s width (as tick-label wrapping does);
  without one, and with `theme(strip.clip = "off")`, the label stays on
  one line. So it does when the wrapped strips would take more than a
  quarter of the plot’s height between them, rather than squeeze the
  panels. Under free y scales the wrap width leaves out each panel’s own
  y axis labels (as does the x tick-label wrap budget, which counted
  only one). Strips whose labels fit are unchanged.
  [`label_wrap_gen()`](https://r-vellum.github.io/vellumplot/reference/labellers.md)
  still wraps by character count (VP-177).

- [`plot_alt()`](https://r-vellum.github.io/vellumplot/reference/plot_alt.md)
  and the SVG description name a guide’s own title,
  `guides(colour = guide_legend(title = ))` or a scale’s `guide =`, as
  the legend or axis draws it; before they ignored it and named the
  scale name or the mapped variable (VP-178).

- Rows a position transform cannot map (a log axis at 0 or below) now
  count in the “Removed n rows containing missing values or values
  outside the scale range” warning, as
  [`spec_diagnose()`](https://r-vellum.github.io/vellumplot/reference/spec_diagnose.md)
  counts them, for marks that draw rows (points, lines, paths, steps,
  areas and the like) under the identity stat. So do rows a scale’s
  `oob` censors on a line, path, step or area, which keeps them as a
  gap. A row outside the limits under the default `oob` (or `"keep"`) is
  drawn where it falls and clipped by the panel, and the limits are
  expanded, so it often still shows: it does not warn, as in ggplot2
  with `oob_keep`. The drawing is unchanged (VP-179).

- [`spec_to_json()`](https://r-vellum.github.io/vellumplot/reference/spec_to_json.md)
  gives the same clear message for a rich or expression scale name,
  guide title or break label as it gives for
  [`labs()`](https://r-vellum.github.io/vellumplot/reference/labs.md)
  (“a rich label … is not serializable; use a plain string”), instead of
  “value is a function or opaque object” (VP-180).

- In HTML output the chunk options `fig-width` / `fig-height` /
  `fig-asp` (`fig.width` / `fig.height` / `fig.asp`) now size the
  dimensions a plot was not given: a
  [`vplot()`](https://r-vellum.github.io/vellumplot/reference/vplot.md)
  without `width` / `height`, or a composition of such plots without its
  own size, is laid out at that size, and a chunk’s `fig-width` also
  caps its display width (CSS `max-width`), so it still shrinks to a
  narrower column but a small figure is no longer stretched to fill it.
  A `fig-asp` alone sets the height to the plot’s width times the
  aspect. A chunk’s `out-width` becomes the figure’s CSS width. Before,
  the inline SVG always filled the column and these options did nothing.
  A size passed to
  [`vplot()`](https://r-vellum.github.io/vellumplot/reference/vplot.md)
  or a composition (even `width = 6, height = 4`) is kept, and so is the
  plot’s size when a chunk sets a value equal to the document’s default,
  or only a document-wide `fig-asp` applies (VP-165).

- A nested composition in the first or last row of a composition with a
  figure title, subtitle, caption or collected legend band now drops its
  own outer margin on the band’s side, as plot cells there already did.
  Before, the gap between the band and the nested panels was one plot
  margin larger than beside a plot cell (VP-168).

- A keyed line, path or polygon drawn from several rows
  ([`mark_line()`](https://r-vellum.github.io/vellumplot/reference/mark_point.md),
  [`mark_path()`](https://r-vellum.github.io/vellumplot/reference/mark_polygon.md),
  [`mark_area()`](https://r-vellum.github.io/vellumplot/reference/mark_area.md),
  … with `data_id`) now lists the keys of the rows it draws in a
  `row_keys` element field, and their cross-view identities in
  `row_joins` in a composition or facet. vellum keys such a mark with
  one key, its first row’s, so a crosstalk filter in vellumwidget hid
  the whole series when that row was filtered out, and a point layer
  with the same `data_id` shared the line’s key. Such a mark now has a
  series key of its own, `"<first row key>\u241fs<layer>"`, apart from
  every row key. Rows the mark does not draw (a missing position) are
  left out. Marks drawn from one row, series whose rows share one key,
  and series whose keys follow no integer pattern beyond 1000 runs
  (`r1`..`r20000`, in any order, is one run) keep their first row’s key
  and no `row_keys`. Update vellumwidget along with this: an older
  vellumwidget doesn’t know the series key, so a crosstalk filter hides
  every such line and a linked selection never reaches it (X-15).

- `mark_ribbon(y =, xmin =, xmax =)` draws a horizontal ribbon along
  `y`. Before, a ribbon with an `xmin`/`xmax` range and no `ymin`/`ymax`
  drew nothing (and warned about a missing value it never drew). The
  orientation is read from the range, or set with the new `orientation`
  argument; the horizontal ribbon leaves gaps at missing values like a
  vertical one. An axis no layer maps directly is now titled by its
  mapped range, as in ggplot2: a horizontal ribbon’s or interval’s x
  axis by `xmin`, a ribbon’s y axis by `ymin`, instead of “x” / “y”. A
  ribbon given both ranges, half of one, neither, or an `orientation`
  that contradicts its range is now an error instead of drawing nothing
  (VP-169).

- A
  [`mark_line()`](https://r-vellum.github.io/vellumplot/reference/mark_point.md),
  [`mark_path()`](https://r-vellum.github.io/vellumplot/reference/mark_polygon.md)
  or
  [`mark_step()`](https://r-vellum.github.io/vellumplot/reference/mark_area.md)
  with a missing value now counts the row in its “Removed n rows
  containing missing values” warning, as
  [`spec_diagnose()`](https://r-vellum.github.io/vellumplot/reference/spec_diagnose.md)
  already reported it and as areas count theirs. The line still breaks
  there, drawn as before. The warning names
  [`mark_path()`](https://r-vellum.github.io/vellumplot/reference/mark_polygon.md)
  for a path rather than
  [`mark_line()`](https://r-vellum.github.io/vellumplot/reference/mark_point.md)
  (VP-170).

- A scale name or guide title given as a plotmath
  [`expression()`](https://rdrr.io/r/base/expression.html) or quoted
  call, such as `scale_x_continuous(name = expression(alpha^2))`,
  `guide_legend(title = quote(beta[i]))` or `sec_axis(name = )`, is
  typeset as
  [`labs()`](https://r-vellum.github.io/vellumplot/reference/labs.md)
  typesets one, instead of drawing its source text. The alt text reads
  it as plain text (“α^2”) (VP-171).

- The alt text
  ([`plot_alt()`](https://r-vellum.github.io/vellumplot/reference/plot_alt.md))
  and the SVG’s accessible `<title>`/`<desc>` read a
  [`tex()`](https://r-vellum.github.io/vellumplot/reference/tex.md) or
  [`plotmath()`](https://r-vellum.github.io/vellumplot/reference/tex.md)
  title, and inline `$...$` math in an
  [`md()`](https://r-vellum.github.io/vellumplot/reference/md.md) title,
  as plain text instead of TeX source: Greek letters and common symbols
  become Unicode characters, `\frac{a}{b}` reads “a/b”, styling and
  spacing commands drop out, so `tex("\\alpha^{2}")` reads “α^2”. A
  literal or escaped `$` in an
  [`md()`](https://r-vellum.github.io/vellumplot/reference/md.md) title
  (a price) stays as it is (VP-172).

- A plot of reference rules alone, such as
  `vplot(df) |> mark_rule(x = col)`, draws them over an empty cross
  axis, as a rug alone does, instead of failing with “No layer maps y”.
  The empty axis keeps a
  [`labs()`](https://r-vellum.github.io/vellumplot/reference/labs.md)
  title and scale limits given for it. Any other layer without that
  position still asks for one (VP-173).

- A wrapped discrete x tick label with a word wider than its share of
  the panel no longer runs into the neighbouring label. The word wrap
  gave such a word a line of its own but never broke it, so it spread
  past its tick’s box. It is now broken across at most three lines, at a
  hyphen it already has or between letters with a hyphen added, so every
  piece fits the box (less a 1 mm gutter) with at least five letters a
  piece. The labels keep their size and none is dropped. A word too long
  to break that way is left whole, as before. Only Latin, Greek and
  Cyrillic words are broken, never numbers, codes or other scripts;
  labels without such a word draw exactly as before (VP-174).

- An area or ribbon now leaves a gap at a missing value (`NA`), as a
  line does. A stacked
  [`mark_area()`](https://r-vellum.github.io/vellumplot/reference/mark_area.md)
  used to draw a missing height as zero, dipping to the baseline; an
  identity area or a
  [`mark_ribbon()`](https://r-vellum.github.io/vellumplot/reference/mark_area.md)
  dropped its first run and joined across the gap with a diagonal face.
  Each series is still one element, drawn in runs between its missing
  values. In a stack, the groups above a missing height keep their
  place: they sit on that height interpolated from its neighbours in its
  own series (and, under `position = "fill"`, it counts in the total),
  though the series itself isn’t drawn there. A missing height at the
  start or end of a series has no neighbour to interpolate from, so the
  groups above it break there too. The missing rows are counted once in
  the layer’s “Removed n rows containing missing values” warning and in
  [`spec_diagnose()`](https://r-vellum.github.io/vellumplot/reference/spec_diagnose.md).
  An infinite value is not a gap. In an animation, an area that gains or
  loses a gap between states switches to its new shape halfway through
  the transition instead of morphing (VP-162).

- [`vconcat()`](https://r-vellum.github.io/vellumplot/reference/concat.md)
  takes `heights` and
  [`hconcat()`](https://r-vellum.github.io/vellumplot/reference/concat.md)
  takes `widths`, passed on to
  [`concat()`](https://r-vellum.github.io/vellumplot/reference/concat.md).
  Before, `vconcat(a, b, heights = c(3, 1))` went through to
  [`concat()`](https://r-vellum.github.io/vellumplot/reference/concat.md)
  but still counted as a plot when sizing the grid, so it drew a
  three-row grid with an empty last row and no error. Both also take
  `width`, `height` and `dpi` now: `hconcat(a, b, width = 8)` set the
  width but drew a three-column grid for the same reason. Other
  [`concat()`](https://r-vellum.github.io/vellumplot/reference/concat.md)
  arguments given to
  [`hconcat()`](https://r-vellum.github.io/vellumplot/reference/concat.md)
  /
  [`vconcat()`](https://r-vellum.github.io/vellumplot/reference/concat.md)
  (`ncol`, `nrow`, the other axis’s weights), and anything in `...` that
  is not a plot, are now errors. `widths` and `heights` must be
  positive, finite numbers, one for all tracks or one per column / row;
  a string, `NA`, a negative or a surplus weight used to draw without
  complaint. Errors from
  [`hconcat()`](https://r-vellum.github.io/vellumplot/reference/concat.md),
  [`vconcat()`](https://r-vellum.github.io/vellumplot/reference/concat.md)
  and
  [`wrap_plots()`](https://r-vellum.github.io/vellumplot/reference/concat.md)
  now name the function you called (VP-151).

- A composition that can’t be aligned (a faceted, polar, sf or
  fixed-aspect cell, a `design`, insets, or a nested composition) now
  draws its figure `title`, `subtitle` and `caption`, in bands above and
  below the cells as in the aligned layout, and collects identical
  legends into one under `guides = "collect"` (the default), placed by
  the composition’s `legend.position`. As in the aligned layout, every
  legend outside a panel is collected (identical ones once), while a
  legend inside a panel, or beside each facet panel, stays with its
  cell. Before, this layout drew the title only into the SVG alt text
  and kept every cell’s legend. The collected legend of either layout
  keys its swatches when a cell is interactive, so vellumwidget can
  highlight a series from it; an aligned composition’s never did. A
  composition holding another composition takes this layout, so its own
  title is drawn now too (VP-152).

- Aligned compositions no longer stretch fixed-aspect plots: a cell with
  [`coord_fixed()`](https://r-vellum.github.io/vellumplot/reference/coord_cartesian.md),
  a theme `aspect.ratio` or a Venn diagram
  ([`vvenn()`](https://r-vellum.github.io/vellumplot/reference/vvenn.md))
  now takes the cell-by-cell layout, as polar and sf cells do, and keeps
  its aspect inside its cell. `hconcat(vvenn(a), vvenn(b))` drew its
  circles as ellipses (VP-154).

- [`spec_diagnose()`](https://r-vellum.github.io/vellumplot/reference/spec_diagnose.md)
  and its `$report` now count the rows a point or text mark draws
  nothing for because their size is missing (under `missing`) or
  censored by the size scale (under `limits`), from the same tally as
  the compile’s “Removed n rows” warning, so the two agree. The
  `missing` reason reads “missing a position or size value”. A layer
  drawn in every panel because its data lacks the facet variable now
  counts each of its rows once in the warning too, as in the report and
  in ggplot2 (VP-149).

- [`animate()`](https://r-vellum.github.io/vellumplot/reference/animate.md)
  gives the “Removed n rows containing missing values” warning once per
  layer, as a static plot does, instead of once while pooling the
  states’ scales and again for every keyframe (or every frame of a
  reveal). The count covers the whole animation, for missing positions
  and sizes alike, and includes the rows that are in no frame: those
  with a missing transition state, or a missing
  [`transition_reveal()`](https://r-vellum.github.io/vellumplot/reference/transition_reveal.md)
  value (VP-150).

- A composition that can’t be aligned (a faceted, polar or sf cell, a
  `design`, or insets) now draws its `tag_levels` tags. As in the
  aligned layout, each row of cells gets a band above it as tall as its
  tallest tag, and the tag sits at the cell’s top-left corner. Spacers
  get no tag. Before, this layout drew no tags at all (VP-145).

- The room reserved for end tick labels no longer comes out up to ~2 mm
  too wide when the x labels wrap. A left / right spacer narrows the
  panels, so the labels wrap narrower and reach less far than the first
  measurement said. The spacers now settle at what the wrapped labels
  need, with long labels at both ends sharing the room. Plots whose x
  labels don’t wrap keep their layout (VP-146).

- The room reserved for end tick labels no longer comes out up to ~3 mm
  too wide on one side where an end label’s wrap switches near the
  solution (its wrapped lines reach much less far than its single line).
  The solve raised every side by one shared amount, so a side the
  other’s wrap held up kept room it did not need. Each side is now
  shrunk on its own afterwards, the others regrown where the wider panel
  needs it, and only spacers that cover every label are kept, so nothing
  clips. This applies to single plots; compositions wrap their labels
  before the spacer is solved and are unchanged (VP-203).

- [`vvenn()`](https://r-vellum.github.io/vellumplot/reference/vvenn.md)
  keeps long set names inside the plot box. A name that fits is drawn as
  before. A longer one is measured in the label font against the panel
  as laid out (after the plot margin, titles and, in a composition, the
  cell’s share), and wraps: with two sets, within its own half, so the
  two names can’t collide. Extra lines grow away from the circles. The
  font shrinks for a word too long for its room or, on a small plot, a
  name too tall for it, and the name moves inward only as far as it has
  to (VP-148).

- `mark_rule(x = 0)` now draws a vertical line at zero: an `x` or `y`
  given to a rule is read as `xintercept` / `yintercept`. Before, it was
  kept as a position nothing drew, so the rule silently vanished, and
  when the rule was the first layer the axis was titled “0”. A mapped
  `y = col`, which also drew nothing, now draws one rule per row. The
  same holds for rules from
  [`from_spec()`](https://r-vellum.github.io/vellumplot/reference/as_spec.md)
  and for a Vega-Lite `rule` with only an `x` or `y` field (one with a
  second position, a Vega-Lite segment, is left alone). Given alongside
  its intercept, `x` / `y` is dropped with a warning.
  [`?mark_point`](https://r-vellum.github.io/vellumplot/reference/mark_point.md)
  now documents `xintercept` and `yintercept` (VP-156).

- [`animate()`](https://r-vellum.github.io/vellumplot/reference/animate.md)’s
  hint to give marks a `data_id` now fires for an ungrouped layer (plain
  `mark_point(x, y)`) whose number of rows changes between states; it
  never did, because the layer’s single group has an empty name. It now
  compares only states that play one after the other (and the last with
  the first when the animation wraps), so it no longer fires for groups
  that appear in only one state (as with
  `mark_point(color = factor(cyl)) |> transition_states(cyl)`): those
  marks enter and exit instead of pairing by row order (VP-159).

- [`vchord()`](https://r-vellum.github.io/vellumplot/reference/vchord.md)
  fits its sector labels to the panel it is actually drawn in. The label
  room was set from the page size before the layout existed, so a wide
  plot margin, a title or a composition cell left too little room and
  the labels were cut off at the panel edge. Once the panel is laid out
  the ring, ribbons and labels now scale to fit it. In a panel too small
  for the labels around a reasonable ring (a quarter of the panel’s
  half-width) the label font shrinks, to 60% at most; in a smaller panel
  still, the labels can clip (VP-155).

- A wrapped tick label at the end of an axis now reserves half its
  widest line beyond the end break, not half its wrap width: less for
  short lines, and the full room for a word wider than the wrap width,
  which gets a line of its own (VP-153).

- `guide_axis(minor.ticks = TRUE, cap = "both")` caps the axis line at
  the outermost tick, major or minor, as ggplot2 does. Before, the line
  stopped at the end break and a minor tick hung past each end (VP-158).

- [`labs()`](https://r-vellum.github.io/vellumplot/reference/labs.md)
  typesets a plotmath expression: `labs(x = expression(alpha^2))` (or a
  quoted call) goes through
  [`plotmath()`](https://r-vellum.github.io/vellumplot/reference/tex.md)
  and draws as math, as in ggplot2. Before, it drew the expression’s
  source text, `alpha^2`. The alt text and the SVG title and description
  read it as plain text (“α^2”), not as TeX. Only the first element of
  an [`expression()`](https://rdrr.io/r/base/expression.html) is used,
  with a warning when there are more; `alt` must stay plain text. The
  math is set in vellum’s math font, not the theme’s (VP-163).

- vellumplot now requires vellum 0.18.0 or later, the first release that
  writes PowerPoint. With vellum 0.17.0 installed,
  `render_plot(p, "x.pptx")` and
  [`vellum::as_dml()`](https://r-vellum.github.io/vellum/reference/as_dml.html)
  failed (VP-160).

- A selection declared on an
  [`inset()`](https://r-vellum.github.io/vellumplot/reference/inset.md)
  plot now reaches the composition’s interaction model, registered on
  the inset’s scope (`cells = "cell-1:inset-1"`). Before, only the
  composition’s cells were read, so vellumwidget did not know about the
  selection. A click still dimmed the other marks, but a condition’s
  `if_false` colour was never applied. A cell conditioning on a
  selection that only an inset declared failed with “undeclared
  selection”. An inset’s condition tags now take its scope when a cell
  or another inset uses the same tag (`"cell-2:inset-1:s:color"`), as
  two cells’ do (VP-192).

- A plot that declares a selection, filter or scale bind, or a layer
  with a
  [`condition()`](https://r-vellum.github.io/vellumplot/reference/condition.md),
  but no `data_id` or `tooltip` (say, just
  [`select_point()`](https://r-vellum.github.io/vellumplot/reference/select_point.md))
  now keys its legend swatches, and its marks carry their legend series.
  Before, the marks were keyed but the swatches were not, so clicking
  the legend did nothing in vellumwidget; and a cell keyed only by a
  condition on another cell’s selection kept its marks out of a
  collected legend’s series (VP-193).

- A nested composition that collects its legend (`guides = "collect"`,
  the default) now hands that legend to an enclosing composition that
  collects too, as patchwork does. Before,
  `vconcat(hconcat(p, p |> facet_wrap(~am)), p)` drew the same legend
  twice: once beside the nested row and once for the whole figure. The
  outer legend now pools the nested guides with its own cells’, and the
  nested composition draws no legend band. A nested composition with
  `guides = "keep"` keeps its cells’ legends, an outer composition with
  `guides = "keep"` leaves each nested one its own collected legend, and
  a nested composition with `legend.position = "none"` adds nothing to
  the outer legend (VP-194).

- `labels` on a continuous position scale
  ([`scale_x_continuous()`](https://r-vellum.github.io/vellumplot/reference/scale_x_continuous.md),
  [`scale_y_log10()`](https://r-vellum.github.io/vellumplot/reference/scale_x_continuous.md),
  [`scale_x_date()`](https://r-vellum.github.io/vellumplot/reference/scale_x_date.md)
  and the rest) and on a continuous colour or fill scale
  ([`scale_color_continuous()`](https://r-vellum.github.io/vellumplot/reference/scale_color_continuous.md),
  [`scale_fill_viridis_c()`](https://r-vellum.github.io/vellumplot/reference/scale_viridis.md)
  …) now takes a labelling function, such as
  [`scales::label_percent()`](https://scales.r-lib.org/reference/label_percent.html):
  it is given the in-range break values and returns one label each, as
  in ggplot2 and as
  [`sec_axis()`](https://r-vellum.github.io/vellumplot/reference/sec_axis.md)
  and the discrete scales already did. Before, a function errored with
  “Got 1 label for 4 breaks”. A binned legend scale, whose labels name
  classes, refuses a function with a clear message (VP-202).

- `mark_bar(y = <discrete>)` with no `x`, or with a numeric or date `x`,
  now draws horizontal bars (see New features, VP-207): a horizontal
  count failed with “cannot replicate NULL to a non-zero length”, and a
  numeric `x` drew zero-height bars without a word (VP-201).

- Rows outside a discrete position scale’s `limits`
  (`scale_x_discrete(limits = c("a", "b"))`), a missing value included,
  are now removed with the usual “Removed n rows containing missing
  values or values outside the scale range” warning, and
  [`spec_diagnose()`](https://r-vellum.github.io/vellumplot/reference/spec_diagnose.md)
  counts them under `limits`. Before, they were dropped without a word
  and reported as shown. They are removed before the stat, so a count
  bar does not count them, and before the other scales are trained, so
  the `y` range leaves them out too; a colour or fill legend likewise
  leaves out a level that only the removed rows use. This deliberately
  differs from ggplot2, which still trains `y` and the legends on them,
  leaving room and keys for points that are not drawn (VP-200).

- [`mark_histogram()`](https://r-vellum.github.io/vellumplot/reference/mark_histogram.md)
  and
  [`mark_freqpoly()`](https://r-vellum.github.io/vellumplot/reference/mark_histogram.md)
  on a transformed x axis
  ([`scale_x_log10()`](https://r-vellum.github.io/vellumplot/reference/scale_x_continuous.md),
  [`scale_x_sqrt()`](https://r-vellum.github.io/vellumplot/reference/scale_x_continuous.md),
  a `trans`) now bin in transformed space, as ggplot2 does, so the bins
  are of equal width on the axis and the counts match ggplot2’s. Before,
  they binned in data units, so on a log axis the bins shrank to slivers
  on the left, and the bars were sized in data units on a log scale.
  `binwidth`, `boundary` and `center` are now in transformed units
  (`binwidth = 0.1` on a log10 axis is a tenth of a decade), and
  `breaks` stay in data units; a break at 0 on a log axis bounds the
  first bin from the smallest value. A value the axis cannot show (a
  zero on a log axis) is left out with the histogram’s “Removed n rows
  containing non-finite values” warning, instead of opening a bin with
  an unmappable left edge; an all-zero log histogram no longer adds base
  R’s “NaNs produced” to its axis error. Other stats on transformed axes
  are unchanged (VP-196).

### Documentation

- [`vtable()`](https://r-vellum.github.io/vellumplot/reference/vtable.md)
  no longer says a table can be dropped into a composition: a table is
  not a plot, and
  [`hconcat()`](https://r-vellum.github.io/vellumplot/reference/concat.md),
  [`vconcat()`](https://r-vellum.github.io/vellumplot/reference/concat.md),
  [`concat()`](https://r-vellum.github.io/vellumplot/reference/concat.md)
  and
  [`inset()`](https://r-vellum.github.io/vellumplot/reference/inset.md)
  reject it (VP-247).

- The default edge colour of
  [`mark_edges()`](https://r-vellum.github.io/vellumplot/reference/mark_graph.md)
  and
  [`mark_edge_bundle()`](https://r-vellum.github.io/vellumplot/reference/mark_graph.md)
  is now documented: edges draw `"grey40"` so the nodes on top stand
  out, and their edge-width legend keys take the same grey. ggraph draws
  edges black; set `color = "black"` on the edge layer to match it
  (VP-117).

- The interactivity article says how inset keys are scoped and that
  legend swatch keys name the series (`"legend:color:4"`), not the
  legend: two legends of one series, such as two nested compositions
  that each collect a legend, share their swatch keys on purpose, and
  vellumwidget drives them as one (VP-184).

- [`?sec_axis`](https://r-vellum.github.io/vellumplot/reference/sec_axis.md),
  which
  [`?scale_x_continuous`](https://r-vellum.github.io/vellumplot/reference/scale_x_continuous.md)
  points to for `sec.axis`, no longer mentions the removed `|` and `/`
  composition operators: a secondary axis is not drawn in a composition
  made with
  [`hconcat()`](https://r-vellum.github.io/vellumplot/reference/concat.md),
  [`vconcat()`](https://r-vellum.github.io/vellumplot/reference/concat.md)
  or
  [`concat()`](https://r-vellum.github.io/vellumplot/reference/concat.md)
  (VP-164).

- The facets-and-composition article no longer prints a message or gt’s
  startup output into the page; its bottom-legend facet example is
  taller so the per-panel legends fit, the three-plot
  [`concat()`](https://r-vellum.github.io/vellumplot/reference/concat.md)
  and the sparklines get explicit sizes, and the non-aligned and nested
  composition examples now show their titles (D-35).

- The articles cover more of the package (D-20 to D-23, D-25). “Effects
  and themes” gains font weight, brand weights,
  [`element_geom()`](https://r-vellum.github.io/vellumplot/reference/element_geom.md)
  mark colours and the layout’s use of the theme font. “Statistical
  marks” gains ggplot2-style histogram binning,
  [`mark_freqpoly()`](https://r-vellum.github.io/vellumplot/reference/mark_histogram.md),
  [`mark_quantile()`](https://r-vellum.github.io/vellumplot/reference/mark_quantile.md),
  [`mark_density_2d()`](https://r-vellum.github.io/vellumplot/reference/mark_density_2d.md)
  and horizontal box plots, half-eyes and error bars. “Marks, layer by
  layer” gains the free-form marks
  ([`mark_rect()`](https://r-vellum.github.io/vellumplot/reference/mark_rect.md),
  [`mark_polygon()`](https://r-vellum.github.io/vellumplot/reference/mark_polygon.md),
  [`mark_path()`](https://r-vellum.github.io/vellumplot/reference/mark_polygon.md),
  [`mark_curve()`](https://r-vellum.github.io/vellumplot/reference/mark_segment.md),
  [`mark_spoke()`](https://r-vellum.github.io/vellumplot/reference/mark_segment.md)),
  the `group` aesthetic and a “Missing values” section. “Scales and
  guides” gains
  [`guide_axis()`](https://r-vellum.github.io/vellumplot/reference/guide_axis.md),
  [`guide_bins()`](https://r-vellum.github.io/vellumplot/reference/guide_bins.md),
  `guide =` on date scales, `drop =` on the discrete scales, the newer
  scale constructors and merged colour + fill legends, and no longer
  says a mapped `linewidth` steps at each vertex. “Accessibility” and
  “Spatial and networks” describe rich-label alt text, the node-pie
  legend, tapering flow-map branches and their widget keys, and
  [`theme_void()`](https://r-vellum.github.io/vellumplot/reference/theme_gray.md)’s
  missing margin.
  [`?guide_bins`](https://r-vellum.github.io/vellumplot/reference/guide_bins.md)
  no longer links to a `scale_alpha_binned()` that vellumplot doesn’t
  have.

- The animation article is brought up to date (D-17): faceted animations
  (with per-panel scales refused), how marks are matched (`data_id`,
  then group, then row order),
  [`transition_reveal()`](https://r-vellum.github.io/vellumplot/reference/transition_reveal.md)
  revealing along `along`, morphing lines, frame variables in titles and
  [`mark_text()`](https://r-vellum.github.io/vellumplot/reference/mark_text.md),
  `Date` / `POSIXct` times, per-aesthetic
  [`ease_aes()`](https://r-vellum.github.io/vellumplot/reference/ease_aes.md),
  `start_pause` / `end_pause` / `rewind`,
  [`anim_frame()`](https://r-vellum.github.io/vellumplot/reference/anim_frame.md)
  posters, `.apng`, video and WebP advice, and the one-per-animation
  missing-values warning. Its keyframe figure, which drew nothing, now
  shows.
  [`?anim_save`](https://r-vellum.github.io/vellumplot/reference/anim_save.md)
  says which frame an animated SVG shows under reduced motion.

- The facets and composition article covers composition tags
  (`compose_annotation(tag_levels =)` and the tag band), strip text
  clipping with
  [`label_wrap_gen()`](https://r-vellum.github.io/vellumplot/reference/labellers.md)
  and `theme(strip.clip = "off")`, and `inset(align_to =)` (D-18).

- Get started has a “Saving to PowerPoint” section
  (`render_plot(p, "x.pptx")`,
  [`vellum::pptx_pages()`](https://r-vellum.github.io/vellum/reference/pptx_pages.html),
  [`vellum::as_dml()`](https://r-vellum.github.io/vellum/reference/as_dml.html)
  with `officer::ph_with()`), and
  [`?render_plot`](https://r-vellum.github.io/vellumplot/reference/render_plot.md)
  lists `.pptx` (D-19).

- The README lists PowerPoint output, math labels,
  [`theme_brand()`](https://r-vellum.github.io/vellumplot/reference/theme_brand.md),
  faceted animation, frame variables and the ggplot2-parity work, and
  the articles no longer say output is PNG, SVG and PDF only (D-24).

- [`?render_plot`](https://r-vellum.github.io/vellumplot/reference/render_plot.md)
  has a PowerPoint example (VP-160), and Get started’s “Saving to
  PowerPoint” section links to vellum’s PowerPoint article (D-36).

- [`?mark_polygon`](https://r-vellum.github.io/vellumplot/reference/mark_polygon.md)
  gives the default fill as the theme’s `col_mix(ink, paper, 0.2)` from
  [`element_geom()`](https://r-vellum.github.io/vellumplot/reference/element_geom.md),
  which is `"grey20"` only on a black-ink, white-paper theme, rather
  than a fixed `"grey20"` (VP-157).

### Internal

- The tests follow the R files: `tests/testthat/test-<file>.R` tests
  `R/<file>.R` (a large one splits as `test-<file>-<topic>.R`), with
  shared helpers in `helper-*.R`. Test names and comments describe
  behaviour, not tracker ids or review rounds, and `devtools::test()`
  runs without warnings.

- `tools/jarl.sh` runs jarl at the version CI pins (0.7.1), installing
  it once outside the package, so a local finding count matches CI’s
  (tools/README.md, X-22).

- Internal: a safety net for the layout refactor. `test-layout-matrix.R`
  draws a pairwise (all-pairs) matrix of layout features (composition
  kind, facets, legend position and collection, secondary axes, coords,
  marginals, insets, long labels, page sizes, titles, interactivity,
  animation) and snapshots each case’s viewport tree, text, key prefixes
  and the widget’s `scene_model()` metadata, plus an SVG hash on macOS.
  `tools/layout-corpus.R` renders the articles, examples, Rd examples
  and gallery pages to SVG and diffs two renders, so a branch can be
  compared with main scene by scene. `tools/layout-mutations.R` checks
  that typical refactor slips fail the matrix. `tools/README.md` says
  how to use them (R-15).

- Internal: one scope value names every viewport and key prefix. The
  caller that places a plot (a composition, a table, an inset, a plot
  drawn as a mark) builds its scope and passes it to `.draw_plot()`,
  `.plan_plot()`, `.draw_subplot_aligned()` and the composition drawers,
  and `.scope_name()` derives every name from it (R/scope.R documents
  the scheme). The cell counter and the inset hand-over globals are
  gone, and what a composition decides for its children (collected
  legend keys, a nested composition giving its legend up, margins
  trimmed next to a figure band) is passed to their draw calls instead
  of riding on the specs as `vp_*` attributes (R-16).

- Internal: explicit draw contexts replace the `.mark_ctx` package
  global. Each compile (a plot, an animation keyframe, a composition, a
  table) owns a compile context holding what it accumulates: the
  provenance table, the text-metric memo and hyphenation cache, the lint
  scales per plot, the repel glyphs, the overrun drops and, in an
  animation, the state its keyframes share. Each plot draw (a single
  plot, a composition cell, an inset, a table sparkline, a plot drawn as
  a mark, a composition’s figure level) gets its own plot context, which
  points to its compile context, with its interaction, paint, page and
  panel, and the panel and layer being drawn. Nesting makes a new one,
  so nothing is saved and restored, and the aligned layout no longer
  carries one cell’s state to the next. The compile context is passed to
  the drawers as an argument; the emitters read the bound context
  through one accessor (R/context.R documents the design). Output is
  unchanged (R-17).

- Internal: a plot is measured once. `.plan_plot()` builds a plot’s
  panels, lays out its grid and solves it on its box (per-panel legends
  collected, long x labels un-wrapped, optional rows dropped), and
  returns a plot plan with a track model: every width and height track
  of the grid by a stable id (`title`, `axis-y-labels`, `strip-col`,
  `panel-col-2`, `gap-row-1`, `marginal-top`, `legend-right`, …), with
  its measured size, what it draws, its drop priority, minimum size and
  wrap and thinning options. `.draw_plot()` now plans the plot and draws
  the plan (`.draw_planned()`), which measures nothing. The aligned
  composition reads its cells’ band sizes off the same plan object.
  R/plot-plan.R documents the plan and the track model. Output is
  unchanged, except for the two fixes listed under Bug fixes (R-18).

- Internal: compositions place plot plans. Every composition cell is
  planned by `.plan_plot()` (now a build, `.plan_build()`, and a solve,
  `.plan_solve()`, so a cell is built once) and drawn by
  `.draw_planned()`. An aligned composition merges its cells’ track
  models by id into its grid, each merged track as large as the largest
  of the cells’ and a track a cell lacks padded with an empty one, and
  draws each cell into its tracks; the merged track model keeps the
  inputs of the coming layout solve. `.draw_subplot_aligned()`, the cell
  measurement it read (`.plan_aligned_cell()`, `.plot_bands()`) and its
  band drawer are gone, and the composition’s x-label wrap measures
  through the plot’s (`.x_wrap_at()`). Collected legends are pooled from
  the plans the cells draw from. Insets, plots drawn as marks and a
  table’s sparklines are planned on their own box. Output is unchanged,
  except for the fixes listed under Bug fixes: marginals in aligned
  cells, the collected legends of independent compositions, plots drawn
  as marks,
  [`coord_trans()`](https://r-vellum.github.io/vellumplot/reference/coord_trans.md),
  [`theme_sketch()`](https://r-vellum.github.io/vellumplot/reference/theme_sketch.md)
  and masks in aligned cells, a marginal cell’s legend, the marginal
  next to a secondary axis, and insets, plots drawn as marks and
  sparklines on their own box; and for the faceted cells that now align
  (R-19).

- Internal: one layout solve (R/layout-solve.R). A plot’s grid is solved
  in one documented order: x-label and strip wrap, end-tick spacers,
  then, while the panels are too short or narrow, un-wrapping and drops,
  then thinning. What may be dropped, in which order and under which
  name is one table, `.DROP_TABLE`, which the code reads
  (`.OVERRUN_DROPS` documented an order that `.drop_overrun_row()`
  hard-coded; both are gone, VP-260), and the drops are decided by
  arithmetic over the plan’s track model. An aligned composition solves
  its merged grid with the same solve (`.comp_solve()`, over
  `.comp_track_model()`), its figure bands going before the cells’ rows
  of each kind; an independent composition decides its figure bands
  against its cells’ solves; insets, plots drawn as marks and sparklines
  solve on their own box. One rule decides whether x labels may wrap,
  and one thinning step (`.panel_keeps()`) serves plots and composition
  cells, primary and secondary axes. The composition’s own row-drop
  loop, its separate thinning and the seam.R overrun loop are gone. The
  overrun warning is raised in one place and names the box (R-20).

## vellumplot 0.25.1

### Bug fixes

- A row whose `size` is missing is no longer drawn as a `NaN`-sized mark
  (which crashed R in PDF output, VR-38). As in ggplot2, it is left out
  and counted in the layer’s one “Removed n rows containing missing
  values” warning, together with any missing positions; a size censored
  by `oob = "censor"` makes it say “missing values or values outside the
  scale range”. This covers an `NA` under a continuous size scale, an
  `NA` level of a discrete size scale with no `na.value`, and a constant
  `size = NA`, for
  [`mark_point()`](https://r-vellum.github.io/vellumplot/reference/mark_point.md),
  [`mark_nodes()`](https://r-vellum.github.io/vellumplot/reference/mark_graph.md),
  [`mark_pointrange()`](https://r-vellum.github.io/vellumplot/reference/mark_boxplot.md)
  (range and point), the text marks
  ([`mark_text()`](https://r-vellum.github.io/vellumplot/reference/mark_text.md),
  [`mark_label()`](https://r-vellum.github.io/vellumplot/reference/mark_text.md),
  [`mark_text_path()`](https://r-vellum.github.io/vellumplot/reference/mark_text_path.md),
  node and edge text,
  [`mark_sf_label()`](https://r-vellum.github.io/vellumplot/reference/mark_sf_label.md),
  which errored) and the point features of
  [`mark_sf()`](https://r-vellum.github.io/vellumplot/reference/mark_sf.md).
  A graph node with a missing size no longer hides every edge.

- A continuous size legend no longer shows an “NA” key, since its
  missing rows draw no mark, matching ggplot2. A discrete size scale
  keeps the key when `na.value` gives those rows a size.

## vellumplot 0.25.0

### New features

- `theme(strip.clip =)` sets whether facet strip text is clipped to its
  strip, with ggplot2’s values: `"inherit"` (the default) and `"on"`
  clip, `"off"` lets a long label run past the strip (VP-143). It
  round-trips through
  [`as_spec()`](https://r-vellum.github.io/vellumplot/reference/as_spec.md)
  /
  [`spec_to_json()`](https://r-vellum.github.io/vellumplot/reference/spec_to_json.md),
  and an unknown value errors.

### Bug fixes

- End-tick spacers (VP-138) on opposite sides are solved together, so a
  top and a bottom (or left and right) spacer no longer leave a
  sub-millimetre clip; a left / right spacer also narrows the x-label
  wrap budget and is counted in the per-panel legend width check
  (VP-140). Aligned compositions that fill the page give the cells on
  their edges the same room, by widening the figure’s margin.

- A composition’s auto-tags (`compose_annotation(tag_levels =)`) take a
  band above each row of cells, sized to the tallest tag as drawn and
  rotated by the `plot.tag` element’s `angle`, like a plot’s own tag
  (VP-142). They used to be drawn over the top-left corner of each panel
  at a fixed angle.

- Venn counts and set names, the compass “N”, graticule labels and
  significance-bracket labels use the theme’s base text family, face and
  weight (VP-139), as the other mark labels have since VP-135. Venn set
  names and the compass “N” stay bold (in the theme’s family). Plots in
  the default font are unchanged.

- [`vtable()`](https://r-vellum.github.io/vellumplot/reference/vtable.md)
  measures its header row in the bold face it draws in (VP-141), so a
  bold header no longer runs past its column. Tables whose header is
  their widest text get slightly wider columns.

- Facet strip text is clipped to its strip (VP-134), as in ggplot2: a
  label wider than its panel no longer runs into the next panel or off
  the page. Use `labeller = label_wrap_gen()` to wrap long labels
  instead; the strip grows to hold every line.

- End tick labels that hang past the panel get room when the plot margin
  cannot hold them (VP-138). With `plot.margin = 0` the top y label (or
  the last x label) was cut at the page edge; a small spacer now
  reserves only the part the margin and the tracks beside the panels do
  not already cover, so plots with the default margin are unchanged.

- Axis gutters measure the widest tick label in the axis text font
  (VP-136). The y tick-label gutter (and the x label row, its wrap check
  and dodged-label spacing) used to measure only the label with the most
  characters, which in a proportional font need not be the widest
  (“iiiiiiii” against “WWWW”), so a wider label could run into the axis
  title. Rich facet strips likewise pick their tallest label in the
  strip font.

- The plot tag and a composition’s title, subtitle and caption reserve
  their rotated extent when their element sets an `angle` (VP-137), as
  axis titles already did, and a rotated title band or tag is centred in
  its track instead of swinging half out of it.

- Chord, sankey, treemap / sunburst / icicle / circle-pack and scale-bar
  labels, and
  [`vtable()`](https://r-vellum.github.io/vellumplot/reference/vtable.md)
  cells, use the family, face and weight of the theme’s base text font
  (VP-135), and are measured in it. They used to draw in the default
  family whatever the theme or
  [`theme_brand()`](https://r-vellum.github.io/vellumplot/reference/theme_brand.md)
  set. Plots in the default font are unchanged.

- Layout measures text in the font the theme draws it in (VP-132).
  Legend labels and titles, axis titles and tick labels, facet strips,
  the tag and the composition title bands used to reserve space for the
  default family in the plain face, so a wider or heavier theme font
  (the `family`, `face`, `weight` or `cex` of an
  [`element_text()`](https://r-vellum.github.io/vellumplot/reference/element.md),
  a
  [`theme_brand()`](https://r-vellum.github.io/vellumplot/reference/theme_brand.md)
  font) could overflow the legend column or run into the axis title.
  Plots in the default font are unchanged.

- [`theme()`](https://r-vellum.github.io/vellumplot/reference/theme_gray.md)
  and
  [`set_theme()`](https://r-vellum.github.io/vellumplot/reference/theme_gray.md)
  on a plot with no theme of its own store the tweak and apply it to the
  default theme when the plot is drawn (VP-133). They used to merge onto
  the default of the moment they were called, so turning
  `options(vellumplot.brand)` on or off between building and printing a
  plot had no effect on it. Plots with an explicit theme, a
  [`theme_brand()`](https://r-vellum.github.io/vellumplot/reference/theme_brand.md)
  of their own, and compositions behave as before. The deferred tweak
  also survives
  [`as_spec()`](https://r-vellum.github.io/vellumplot/reference/as_spec.md)
  /
  [`spec_to_json()`](https://r-vellum.github.io/vellumplot/reference/spec_to_json.md)
  (as `deferred: true` with its settings), so a plot read back still
  picks its default theme when drawn.

## vellumplot 0.24.0

### New features

- [`theme_brand()`](https://r-vellum.github.io/vellumplot/reference/theme_brand.md)
  themes a plot from a brand.yml file, the format of Quarto’s
  `_brand.yml` (F-26). The brand’s background becomes the page, its
  foreground the ink of titles and unmapped marks
  ([`element_geom()`](https://r-vellum.github.io/vellumplot/reference/element_geom.md)),
  its primary colour the accent, and the greys between are
  foreground/background blends, as in brand.yml’s
  `theme_brand_ggplot2()`. `color.palette` (or the primary, secondary, …
  colours) is the default discrete palette, padded with vellumplot’s own
  colours past its length, and the base and headings font families go to
  the text and the titles and strips. It builds on
  [`theme_minimal()`](https://r-vellum.github.io/vellumplot/reference/theme_gray.md)
  (`base =` picks another preset) and keeps the preset’s blank elements
  blank. With no `brand =` it reads the brand Quarto resolved for the
  document being rendered (light or dark, `mode =`), or else the nearest
  `_brand.yml`. `fetch_fonts = TRUE` downloads Google/Bunny brand fonts
  or registers the brand’s font files for the session. Reading a file
  needs the brand.yml package (Suggests).
- `element_text(weight = )` sets a numeric font weight (100 to 900, or a
  name such as `"light"` or `"semi-bold"`), drawn in that face of a
  multi-weight family through vellum’s new `vl_gpar(fontweight = )`
  (F-26). A bold `face` draws at least 700, so `face = "bold"` stays
  bold under a light inherited weight.
  [`theme_brand()`](https://r-vellum.github.io/vellumplot/reference/theme_brand.md)
  maps the brand’s `typography.base.weight` to the text (axis and legend
  titles and labels and the caption stay at least 400) and
  `typography.headings.weight` to the title and strips. Needs vellum
  0.16.0.9001.
- `options(vellumplot.brand = TRUE)` (or a path) themes every plot that
  has no theme of its own with the brand, and says once per session
  which file it used (F-26). Explicit themes are never overridden. Off
  by default. `options(vellumplot.brand.fetch_fonts = TRUE)` fetches
  missing brand fonts for it.
- A composition with no theme of its own draws its page background and
  title bands from its first themed sub-plot’s theme (the page was
  always white), or from the brand when auto-apply is on and no sub-plot
  sets a theme, so composed dark or branded plots have no white margin
  (F-26).
- [`as_spec()`](https://r-vellum.github.io/vellumplot/reference/as_spec.md)
  now also warns when a theme’s default palette is dropped (a brand or
  custom palette; a preset’s own palette still round-trips).

## vellumplot 0.23.1

### Bug fixes

- [`scale_colour_manual()`](https://r-vellum.github.io/vellumplot/reference/scale_color_continuous.md),
  [`scale_fill_manual()`](https://r-vellum.github.io/vellumplot/reference/scale_color_continuous.md)
  and the other manual scales accept a list of rich labels in
  `labels =`, as the discrete scales already did (F-31):
  `labels = list(tex("\\sigma = 1"), "plain")`.

## vellumplot 0.23.0

### New features

- Math labels everywhere a plot draws text (F-31).
  [`tex()`](https://r-vellum.github.io/vellumplot/reference/tex.md) and
  [`plotmath()`](https://r-vellum.github.io/vellumplot/reference/tex.md)
  are re-exported from vellum, and
  [`md()`](https://r-vellum.github.io/vellumplot/reference/md.md) labels
  take inline math between `$` signs. A math label works in every
  [`labs()`](https://r-vellum.github.io/vellumplot/reference/labs.md)
  title (the rotated y title included), in a discrete legend’s
  `labels =` (a list, one label per key; plain strings in the list are
  read as
  [`md()`](https://r-vellum.github.io/vellumplot/reference/md.md)), in
  [`mark_text()`](https://r-vellum.github.io/vellumplot/reference/mark_text.md)
  and
  [`mark_label()`](https://r-vellum.github.io/vellumplot/reference/mark_text.md)
  (one label, or a list with one per row), and in
  [`annotate()`](https://r-vellum.github.io/vellumplot/reference/annotate.md).
  A list may mix rich labels with plain strings; the strings are drawn
  literally (no markdown or `$` is read).

- [`mark_text()`](https://r-vellum.github.io/vellumplot/reference/mark_text.md)
  and
  [`mark_label()`](https://r-vellum.github.io/vellumplot/reference/mark_text.md)
  gain `parse = TRUE`, which reads each label as plotmath, as in ggplot2
  (F-31).

- [`label_parsed()`](https://r-vellum.github.io/vellumplot/reference/labellers.md)
  typesets facet strips from plotmath values, like ggplot2’s labeller of
  the same name; it survives
  [`as_spec()`](https://r-vellum.github.io/vellumplot/reference/as_spec.md)
  (F-31).

### Bug fixes

- A list of rich labels given to a discrete colour scale’s `labels =`
  drew `<object>` in the legend, and so did a mixed list in
  [`mark_text()`](https://r-vellum.github.io/vellumplot/reference/mark_text.md);
  `annotate("text", label = md(...))` failed with “cannot coerce class
  to a data.frame”; and
  [`mark_label()`](https://r-vellum.github.io/vellumplot/reference/mark_text.md)
  flattened rich labels to text (F-31). An NA label with `parse = TRUE`
  draws nothing (no empty
  [`mark_label()`](https://r-vellum.github.io/vellumplot/reference/mark_text.md)
  box).

- Alt text, the accessible name and legend tooltips now use a rich
  label’s text (an
  [`md()`](https://r-vellum.github.io/vellumplot/reference/md.md)
  label’s words, a
  [`tex()`](https://r-vellum.github.io/vellumplot/reference/tex.md)
  label’s TeX source) where they used to skip it or show `<rich text>`
  (F-31).

## vellumplot 0.22.1

### Bug fixes

- Edges stop at the rim of a
  [`mark_node_pie()`](https://r-vellum.github.io/vellumplot/reference/mark_graph.md)
  pie, as they do at a
  [`mark_nodes()`](https://r-vellum.github.io/vellumplot/reference/mark_graph.md)
  marker (VP-130). They used to run to the pie’s centre, so an arrowhead
  into a pie was hidden under it, and parallel or reciprocal edges
  between pies were drawn on top of each other. A vertex with both a
  marker and a pie caps at the larger of the two.

### Documentation

- The
  [`inset()`](https://r-vellum.github.io/vellumplot/reference/inset.md)
  examples and the composition article give their insets a larger box
  (VP-131). Since `align_to = "panel"` became the default (VP-127) the
  fractions are of the panel, and the old boxes left the histogram inset
  cramped.

## vellumplot 0.22.0

### Breaking changes

- A bare name in a mark argument that is not a column of the layer’s
  data and holds a single value is now a setting, not a mapping
  (VP-126). `ink <- "#f4eee0"; mark_ridgeline(color = ink)` draws in
  that colour, like `color = "#f4eee0"`; it used to map the value,
  adding a one-entry legend and a default colour. A non-column name
  holding one value per row still maps, and a column still wins over a
  variable of the same name. `I(x)` forces a setting and `.env$x` forces
  a mapping (with the legend titled `x`). The check runs at draw time
  against the layer’s own data (else the plot’s), and covers the scaled
  aesthetics (`color`, `fill`, `size`, `shape`, `alpha`, `linewidth`,
  `linetype`, `pattern`, `edge_*`); a spec exported with
  [`as_spec()`](https://r-vellum.github.io/vellumplot/reference/as_spec.md)
  /
  [`spec_to_json()`](https://r-vellum.github.io/vellumplot/reference/spec_to_json.md)
  /
  [`spec_to_vegalite()`](https://r-vellum.github.io/vellumplot/reference/spec_to_vegalite.md)
  carries the value. See “Mappings and settings” in
  [`?mark_point`](https://r-vellum.github.io/vellumplot/reference/mark_point.md).

- [`inset()`](https://r-vellum.github.io/vellumplot/reference/inset.md)
  honours `align_to` (VP-127). The default `"panel"` now takes `left` /
  `bottom` / `right` / `top` as fractions of the base plot’s panel area
  (all panels of a faceted plot), `"plot"` of the plot without its
  title, subtitle and caption, and `"full"` of the whole base cell, as
  patchwork’s `inset_element()` does. Insets used to be placed in the
  whole base cell whatever `align_to` said, so an existing inset moves
  into the panel and gets smaller; pass `align_to = "full"` to keep the
  old placement. A composition of several plots still places its insets
  in the whole figure.

- [`theme_void()`](https://r-vellum.github.io/vellumplot/reference/theme_gray.md)
  has no plot margin, matching ggplot2 (VP-128): a void plot now fills
  its box edge to edge, where it kept the 5.5 mm `plot.margin` of
  [`theme_gray()`](https://r-vellum.github.io/vellumplot/reference/theme_gray.md).
  Maps, locator insets and other void plots grow by that margin; add
  `theme(plot.margin = c(5.5, 5.5, 5.5, 5.5))` for the old look.

### New features

- [`mark_node_pie()`](https://r-vellum.github.io/vellumplot/reference/mark_graph.md)
  wedge colours get a legend (VP-123): the `cols` are the categories of
  the fill scale, so the legend names them (untitled unless
  `labs(fill =)` gives a title) and
  [`scale_fill_manual()`](https://r-vellum.github.io/vellumplot/reference/scale_color_continuous.md)
  /
  [`scale_fill_brewer()`](https://r-vellum.github.io/vellumplot/reference/scale_viridis.md)
  recolour the wedges; colours given with `fill =` become the scale’s
  values. `size` can be mapped (`size = total`), drawn through the size
  scale with a size legend of neutral grey discs.

### Bug fixes

- `mark_node_text(repel = TRUE)` leader lines stop at the rim of the
  node glyph under the label (a
  [`mark_nodes()`](https://r-vellum.github.io/vellumplot/reference/mark_graph.md)
  marker or a
  [`mark_node_pie()`](https://r-vellum.github.io/vellumplot/reference/mark_graph.md)
  pie, plus the small gap edges leave) instead of running over it to the
  vertex centre, which made a single-colour pie look as if it had a
  radial line (VP-129). Static renders and widget payloads both carry
  the trimmed leader.

- [`mark_node_pie()`](https://r-vellum.github.io/vellumplot/reference/mark_graph.md)
  draws a node made of a single category as a whole disc (or ring, for a
  donut) instead of a 360-degree wedge, whose radial edges showed a seam
  from the centre to the rim (VP-122).

- [`spec_to_vegalite()`](https://r-vellum.github.io/vellumplot/reference/spec_to_vegalite.md)
  exports `scale: {zero: false}` on a continuous x or y scale whose data
  leaves zero out, so the Vega-Lite chart frames the data as vellumplot
  does instead of stretching the axis to zero (VP-124). A layer’s
  `tooltip =` now exports as Vega-Lite’s `tooltip` channel (a plot with
  any interactivity used to fail to export), and
  [`spec_from_vegalite()`](https://r-vellum.github.io/vellumplot/reference/spec_to_vegalite.md)
  imports the `tooltip` channel (one field, an array of fields, or
  `true`) into the layer’s `tooltip` instead of dropping it.

- [`guide_bivariate()`](https://r-vellum.github.io/vellumplot/reference/guide_bivariate.md)
  sizes its swatches so the break labels on the x edge no longer run
  into each other (VP-125). The automatic size fitted the widest label,
  but the first label starts at its edge rather than centring on it, so
  it could reach the second. The swatch now fits each pair of
  neighbouring labels plus a 1 mm gap.

- A cartesian panel’s scale metadata now says which gridlines the panel
  draws along each axis (`grid = list(major, minor)`, from the theme’s
  `panel.grid.major.*` / `panel.grid.minor.*`), so a widget re-ticking
  the axes draws the same set (VW-66). In a composition, a cell themed
  with `panel.grid = element_blank()` used to get gridlines back in the
  widget.

- [`mark_rule()`](https://r-vellum.github.io/vellumplot/reference/mark_point.md)
  draws under
  [`coord_polar()`](https://r-vellum.github.io/vellumplot/reference/coord_polar.md)
  and
  [`coord_radial()`](https://r-vellum.github.io/vellumplot/reference/coord_polar.md)
  (VP-121), where the layer used to vanish without a warning. An
  intercept on the radius aesthetic is a circle (an arc over a partial
  `coord_radial(end =)` sweep) and one on the angle aesthetic a spoke
  from the inner to the outer radius.

- An aligned composition
  ([`concat()`](https://r-vellum.github.io/vellumplot/reference/concat.md),
  [`hconcat()`](https://r-vellum.github.io/vellumplot/reference/concat.md),
  [`vconcat()`](https://r-vellum.github.io/vellumplot/reference/concat.md))
  draws each sub-plot’s own `labs(title, subtitle, caption, tag)`
  (VP-119). The shared grid reserved their rows but drew nothing into
  them, leaving a blank band above the panel. Each band spans its own
  cell and lines up with the other cells of its row.

- An element set with
  [`theme()`](https://r-vellum.github.io/vellumplot/reference/theme_gray.md)
  is drawn even when its parent is blank, as in ggplot2:
  `theme_void() |> theme(axis.text.x = element_text())` now draws the x
  axis labels, which a blank `axis.text` used to swallow. The element
  takes its unset properties from its nearest non-blank ancestor. A
  preset’s own elements still follow a blank parent, so
  [`theme_classic()`](https://r-vellum.github.io/vellumplot/reference/theme_gray.md)
  and
  [`theme_void()`](https://r-vellum.github.io/vellumplot/reference/theme_gray.md)
  draw no minor gridlines.

- [`animate()`](https://r-vellum.github.io/vellumplot/reference/animate.md)
  no longer suggests a `data_id` for
  [`mark_ridgeline()`](https://r-vellum.github.io/vellumplot/reference/mark_violin.md)
  and
  [`mark_violin()`](https://r-vellum.github.io/vellumplot/reference/mark_violin.md)
  layers. Each ridge or violin is one outline per group, so its rows are
  never paired by order; the hint fired whenever the groups had
  different numbers of rows in different states.

- A secondary axis on a log scale gets log breaks:
  `scale_x_continuous(trans = "log10", sec.axis = sec_axis(~ . * 2.2))`
  ticks the secondary axis at powers of ten, as in ggplot2, where it
  used linear breaks that left one or two crowded labels at the top of
  the range. The secondary’s default breaks now come from the primary
  scale’s transform, and the labels are placed through a lookup grid
  spaced evenly along the axis.

- A fixed-aspect plot
  ([`coord_fixed()`](https://r-vellum.github.io/vellumplot/reference/coord_cartesian.md),
  [`coord_sf()`](https://r-vellum.github.io/vellumplot/reference/coord_sf.md),
  [`coord_polar()`](https://r-vellum.github.io/vellumplot/reference/coord_polar.md),
  `theme(aspect.ratio =)`) placed with
  [`inset()`](https://r-vellum.github.io/vellumplot/reference/inset.md)
  or
  [`vellum::scene_inset()`](https://r-vellum.github.io/vellum/reference/scene_inset.html)
  fits its box (VP-120). It kept the whole box and letterboxed its panel
  inside, so a small locator map sat shrunk in the middle of a mostly
  empty frame.
  [`inset()`](https://r-vellum.github.io/vellumplot/reference/inset.md)
  now shrinks the box to the plot’s shape, keeping the side nearest the
  edge the box sits on, and an aspect-locked plot’s scene tells
  [`vellum::scene_inset()`](https://r-vellum.github.io/vellum/reference/scene_inset.html)
  its shape (needs vellum with `fit =`).
  [`inset()`](https://r-vellum.github.io/vellumplot/reference/inset.md)
  also gains `shadow =` for a soft drop shadow, and names each inset’s
  viewport `"inset-<k>"`.

## vellumplot 0.21.1

### Bug fixes

- Point legend keys of a layer with a tiny constant `size` are no
  smaller than a readable minimum (VP-118):
  `theme(legend.key.point.min =)`, a radius in mm, defaulting to 1 (an
  unsized point’s radius). Since VP-113 (0.21.0) a plot of small points
  keyed its colour, shape, merged and alpha legends at the points’ size,
  too small to read. The cap at half the key side stays; a size legend
  keeps its mapped sizes, an `override.aes` size is kept as given, and
  SVG icon keys keep the key size.

## vellumplot 0.21.0

### Bug fixes

- Point legend keys take a point layer’s constant `size` (VP-113):
  `mark_point(shape = g, size = 1)` keys its shapes at the points’ size
  (with R’s per-shape size factors), not at the larger default key size.
  Colour and alpha keys of a point layer do the same. A size larger than
  the key keeps to the key; a size legend keeps its mapped sizes. SVG
  icon keys keep the key size, as an icon’s `size` scales it far beyond
  a point’s.

- Line-type, line-width and line-only merged legend keys draw in their
  layer’s colour, its default black (the theme’s ink) unless the layer
  sets a constant `color`, and alpha keys of a point or line layer
  likewise (VP-114). They were grey35 and grey20.

- On a narrow date axis the sparser break candidates keep the short
  labels of the denser ones where those stay distinct (VP-116):
  six-monthly breaks read “Jan Jul”, not pretty()’s “2023-01 2023-07”,
  which were wider than the “Jan Apr Jul” that did not fit.

- ggplot2’s point shapes 8 and 11 draw as R draws them (VP-115): 8 is an
  asterisk (a plus over a cross, at the sizes of 3 and 4) and 11 two
  overlaid triangles with R’s proportions, both stroke-only, in the plot
  and in the legend keys. Both drew as an open star.

- ggplot2’s point shapes 7, 9, 10, 12, 13 and 14 draw both of their
  glyphs (a square with a cross, a diamond with a plus, a circle with a
  plus, a square with a plus, a circle with a cross, a square with a
  triangle), as R does; they drew as the plain open square, diamond or
  circle.

- `mark_crossbar(width =)` is in data units, as `mark_errorbar(width =)`
  and `mark_bar(width =)` are and as in ggplot2’s `geom_crossbar()`
  (VP-105). It was a fraction of the band, so on a continuous x a box
  could be many times too wide. The default is now 90% of the band,
  ggplot2’s default (it was 50%), so cross-bars line up with bars and
  error bars. Dodged cross-bars share the width among the groups, and
  the boxes train a continuous axis, so the outer boxes are not clipped.

- [`mark_crossbar()`](https://r-vellum.github.io/vellumplot/reference/mark_boxplot.md)
  draws its middle line 2.5 times as wide as the box outline, as
  ggplot2’s `geom_crossbar()` does; it drew both at one width, so the
  middle value did not stand out.

- ggplot2’s solid point shapes 15-18 and 20 draw as in ggplot2 (VP-106).
  R draws 15-18 without an outline, so a 16 is slightly smaller than a
  19, and 20 (the bullet) at 2/3 the size of 19; vellumplot drew them
  all outlined at full size. Legend keys draw them the same way. By name
  these are `"circle bare"` (and so on, no outline) and
  `"circle small"`.

- Colour and size legend keys draw a point layer’s constant shape
  whatever it is (VP-107): `mark_point(shape = "square", color = g)`
  keys its colours with squares, not circles. VP-103 did this only for
  open and bordered shapes.

- Size and shape legend keys take a point layer’s constant colour:
  `mark_point(size = hp, color = "red")` keyed its sizes in grey.

- Point legend keys default to the points’ own colour (VP-109): size,
  shape and merged size + shape keys of `mark_point(size = hp)` are
  black, as the points are and as ggplot2 keys them, where they were
  grey. A merged size + shape legend takes a constant `color` too, and a
  constant `fill` that colours solid points colours their keys.

- Mapping `shape` to a variable or column of SVG paths warns (VP-112):
  it is a mapping like any other, so the levels cycle through the shape
  palette. The warning points to the literal string (or
  `shape = !!path`) for one icon and to
  [`scale_shape_identity()`](https://r-vellum.github.io/vellumplot/reference/scale_color_identity.md)
  for each row’s own icon.

- ggplot2’s point shape codes draw at R’s size for each symbol (VP-111).
  R’s graphics engine scales its symbols from the circle’s radius:
  triangles (2, 6, 17, 24, 25) are drawn about 1.56 times vellum’s
  triangle, so their area matches the circle’s; the open diamond (5, 9)
  is sqrt(2) and the bordered one (23) 1.25 times vellum’s diamond; the
  bordered square (22) is 0.89 of the open and solid squares (0, 15);
  and the plus (3) and cross (4) are sqrt(2) times vellum’s. vellumplot
  drew them all at one size, so pch 17 looked much smaller than in
  ggplot2. The plain marker names keep their sizes.

- The date-break fit judges each pair of neighbouring labels by the mean
  of their two widths (VP-110). It required the widest label’s width
  between every pair, so a month axis was thinned by its widest month
  name even where narrower names sat side by side; a six-month axis now
  keeps monthly labels on a slightly narrower plot.

## vellumplot 0.20.0

### Bug fixes

- `mark_errorbar(width =)` is in data units, as `mark_bar(width =)` is
  since VP-98 and as in ggplot2’s `geom_errorbar()` (VP-104). It was a
  fraction of the band, so on a continuous x the caps did not match the
  bars (`width = 4` on an axis with a resolution of 10 drew caps 40
  units wide). The default is now 90% of the band, ggplot2’s default and
  a default bar’s width (it was 50%), so error bars over bars span them.
  Dodged error bars share the width among the groups as dodged bars do,
  and the caps train a continuous axis, as bars’ edges do, so the outer
  caps are not clipped.

- ggplot2’s numeric point shapes draw as in ggplot2 (VP-103). The open
  codes 0-14 draw only an outline in the point colour, the solid 15-20
  fill with it, and the bordered 21-25 fill with `fill` inside a `color`
  outline (black by default; unfilled when no `fill` is given). Before,
  all three families drew the same solid marker, so
  `scale_shape_manual(values = c(1, 0))` gave filled circles and
  squares. The variants are also available by name (`"circle open"`,
  `"square filled"`, …). Legend keys follow: shape keys, colour and size
  keys of a point layer with a constant open or bordered shape, merged
  keys and `override.aes = list(shape = )`. In vellumwidget the hollow
  fallback dots (VW-63) now pick these marks up.

- A constant numeric `shape` (`mark_point(shape = 1)`) and numeric codes
  under
  [`scale_shape_identity()`](https://r-vellum.github.io/vellumplot/reference/scale_color_identity.md)
  drew no points at all: the code was read as an SVG icon path. They now
  map to their marker, as
  [`scale_shape_manual()`](https://r-vellum.github.io/vellumplot/reference/scale_shape.md)
  values do.

- A date axis on which no
  [`pretty()`](https://rdrr.io/r/base/pretty.html) breaks fit keeps the
  first and last break of the sparsest candidate with two in range, so
  the reader can still tell the scale (VP-102). VP-92’s fallback could
  leave a single label (a 20-year axis beside a wide legend showed only
  “2000”; it now shows “2000” and “2010”).

- `mark_bar(width =)` is honoured (VP-98): it sets the bar width in data
  units, as in ggplot2’s `geom_bar()`, where it was ignored and bars
  stayed at 90% of the resolution. Dodged bars share it, and the
  continuous-x extent training (VP-90) now follows the drawn bars
  exactly, so a narrow or `position_dodge(width =)` layer pads the axis
  as ggplot2 does.

- [`mark_tile()`](https://r-vellum.github.io/vellumplot/reference/mark_tile.md)
  and
  [`mark_raster()`](https://r-vellum.github.io/vellumplot/reference/mark_tile.md)
  on a continuous axis are no longer clipped at the ends (VP-99): the
  tiles’ edges (centre +/- half the width / height) train the x and y
  scales, as ggplot2 does, the tile version of VP-90. A constant
  `mark_tile(width =, height =)` is honoured too (it was ignored).

- The discrete size and alpha scales
  ([`scale_size_discrete()`](https://r-vellum.github.io/vellumplot/reference/scale_size.md),
  [`scale_size_ordinal()`](https://r-vellum.github.io/vellumplot/reference/scale_size.md),
  [`scale_size_manual()`](https://r-vellum.github.io/vellumplot/reference/scale_size.md)
  and their `scale_alpha_*()` twins) gain `drop =` (VP-100), as VP-91
  gave the colour, fill, shape and linetype scales: `drop = FALSE` keeps
  a factor level no row uses in the legend and the output range.

- Date-break fitting (VP-92) reads `guide_axis(angle =, n.dodge =)` and
  measures the panel the way the layout does (VP-101). Rotated labels
  only need their line height between them, and labels staggered over
  `n.dodge` rows sit `n.dodge` breaks apart, so such an axis gets denser
  breaks. The axis length used to be estimated as 75% of the plot’s
  width. It now subtracts the plot margins, the legends, the other
  axis’s title and label gutter, the title/subtitle/caption bands (for a
  vertical axis) and the panel spacing, so a wide legend thins the date
  labels instead of letting them collide. The wanted gap between labels
  is now 1 mm (was 2 mm, which was calibrated against the rough
  estimate).

- [`mark_edge_bundle()`](https://r-vellum.github.io/vellumplot/reference/mark_graph.md)’s
  legend key is a line, drawn at the bundle’s default 0.3 opacity
  (VP-73). It was a square swatch at full opacity.

- A flow-map trunk’s default tooltip names the destinations it carries
  (VP-74), e.g. “v1 → v3, v5, v8: 35”, or “v1 → v2, v3, v4 + 2 more: 90”
  past three, where it said “v1 → …: 35”.

## vellumplot 0.19.0

### New features

- [`animate()`](https://r-vellum.github.io/vellumplot/reference/animate.md)
  gains `start_pause`, `end_pause` and `rewind` (VP-95), with
  gganimate’s semantics: hold the first / last frame for that many
  frames, and play back to the start; they come out of `nframes`. GIF,
  APNG and SVG files,
  [`anim_frame()`](https://r-vellum.github.io/vellumplot/reference/anim_frame.md)
  and the animated widget’s scrubber all follow them.

- `anim_frame(filename, animation, frame)` saves one frame of an
  animation as a PNG, SVG or PDF (VP-96), drawn exactly as in the
  animation (same frozen scales, tween and frame variables), so a poster
  matches its animation. The default frame is the one shown under
  reduced motion: the final frame of an animation that ends on its last
  state, else the first. Needs vellum’s new `vl_render_frame()`.

- [`mark_text()`](https://r-vellum.github.io/vellumplot/reference/mark_text.md)
  labels may use frame variables in an animation (VP-93):
  `label = "{round(frame_time)}"` (a constant, or a column of templates)
  is filled in on every frame, through vellum’s per-frame text, while
  the label moves as its mark. Repelled and rich-text labels are not
  templated.

- [`animate()`](https://r-vellum.github.io/vellumplot/reference/animate.md)
  tells you, once, when marks without a `data_id` are matched by row
  order within groups whose size changes between states, and suggests a
  `data_id` (VP-87).

- Frame variables in animation titles (VP-82):
  `labs(title = "Year: {round(frame_time)}")`, glue-style, as in
  gganimate. Available: `frame`, `nframes`, `progress` always;
  `closest_state`, `previous_state`, `next_state`, `transitioning` for
  [`transition_states()`](https://r-vellum.github.io/vellumplot/reference/transition_states.md);
  `frame_time` for
  [`transition_time()`](https://r-vellum.github.io/vellumplot/reference/transition_time.md);
  `frame_along` for
  [`transition_reveal()`](https://r-vellum.github.io/vellumplot/reference/transition_reveal.md).
  Each `{...}` is an R expression evaluated per frame. The title,
  subtitle and caption update on **every** frame, not only at keyframes:
  each distinct string is shaped once and swapped into the tweened frame
  by vellum’s new per-frame text (needs vellum 0.13.0.9000). Data labels
  ([`mark_text()`](https://r-vellum.github.io/vellumplot/reference/mark_text.md))
  are not templated. See *Frame variables* in
  [`?animate`](https://r-vellum.github.io/vellumplot/reference/animate.md).

- [`animate()`](https://r-vellum.github.io/vellumplot/reference/animate.md)
  supports faceted plots (VP-84). Every panel of the whole data is drawn
  in every frame (a state with no rows for a panel leaves it empty
  instead of changing the layout, which would cut), the scales are
  frozen across frames as before, and a mark’s identity includes its
  panel, so a row whose facet value changes fades out of one panel and
  into the other rather than sliding across. Per-panel scales
  (`scales = "free"`, `"free_x"`, `"free_y"`, or an independent
  [`resolve_scale()`](https://r-vellum.github.io/vellumplot/reference/resolve_scale.md))
  are refused with a clear message, since frozen scales cannot honour
  them.
  [`transition_reveal()`](https://r-vellum.github.io/vellumplot/reference/transition_reveal.md)
  works with facets too.

- [`anim_save()`](https://r-vellum.github.io/vellumplot/reference/anim_save.md)
  writes `.apng` as well as `.png` (both an animated PNG), and explains
  a video (`.mp4`, `.webm`, …) or `.webp` filename instead of a bare
  “must end in” error: there is no encoder for them, so it suggests
  saving an APNG/GIF and converting it (an `ffmpeg` or `magick`
  one-liner).
  [`render_plot()`](https://r-vellum.github.io/vellumplot/reference/render_plot.md)
  on an animation now says to use
  [`anim_save()`](https://r-vellum.github.io/vellumplot/reference/anim_save.md)
  (or to render the plot before
  [`animate()`](https://r-vellum.github.io/vellumplot/reference/animate.md)
  for a still) instead of a class error (VP-85).

- [`transition_time()`](https://r-vellum.github.io/vellumplot/reference/transition_time.md)
  accepts `Date` and `POSIXct` times (VP-83). They run on their numeric
  value (segments weighted by the day/second gaps) and keep their class
  for `{frame_time}` (with the time zone) and in the cut warning’s state
  names.

### Bug fixes

- [`outline()`](https://r-vellum.github.io/vellumplot/reference/outline.md),
  [`shadow()`](https://r-vellum.github.io/vellumplot/reference/shadow.md)
  and `glow(color =)` on a multi-series line draw one underlay per
  series again (VP-97). The recoloured underlay dropped the colour
  mapping that grouped the line, so its copy joined every series into
  one zig-zag path. The copy now keeps the layer’s grouping (or its
  explicit `group`).

- `nudge_x` / `nudge_y` follow the data axes, as in ggplot2 (VP-88):
  under
  [`coord_flip()`](https://r-vellum.github.io/vellumplot/reference/coord_cartesian.md)
  `nudge_y` moves a label across and `nudge_x` up/down (they used to
  move it along the screen axes, so a flipped bar chart’s labels shifted
  by about one bar), and on a reversed axis a positive nudge points
  toward larger values. Applies to
  [`mark_text()`](https://r-vellum.github.io/vellumplot/reference/mark_text.md),
  [`mark_label()`](https://r-vellum.github.io/vellumplot/reference/mark_text.md)
  and
  [`mark_image()`](https://r-vellum.github.io/vellumplot/reference/mark_image.md).

- Bars, histograms, tiles and boxplot boxes draw on a reversed axis
  again (VP-89):
  [`scale_x_reverse()`](https://r-vellum.github.io/vellumplot/reference/scale_x_continuous.md)
  /
  [`scale_y_reverse()`](https://r-vellum.github.io/vellumplot/reference/scale_x_continuous.md),
  with or without
  [`coord_flip()`](https://r-vellum.github.io/vellumplot/reference/coord_cartesian.md),
  drew no bars because their native width resolved to a negative size.
  Fixed in vellum (needs vellum with VP-89).

- Bars on a continuous x axis are no longer clipped at the ends (VP-90).
  The x scale is now trained on each bar’s edges (centre +/- half its
  width, dodged groups included), not only its centre, as in ggplot2, so
  `mark_bar(x = year, ...)` gets a slightly wider x domain. Explicit
  limits, discrete and binned axes are unchanged. Histograms already
  trained on their bin edges.

- A constant `if_true` in
  [`condition()`](https://r-vellum.github.io/vellumplot/reference/condition.md)
  is a setting, not a mapping (VP-86): `alpha = condition("s", 1, 0.2)`
  no longer adds an alpha legend titled “1” with keys 0.5-1.5. The same
  holds for colour, fill and size
  (`color = condition("s", "red", "grey80")` draws red points and no
  legend), and for a computed constant such as `rgb(1, 0, 0)`. A mapped
  `if_true` still trains its scale and legend as before.

- Date and date-time axes no longer overlap their labels (VP-92). The
  default breaks are chosen by the available width:
  [`pretty()`](https://rdrr.io/r/base/pretty.html) breaks are thinned
  until the widest label, measured with vellum’s text metrics at the
  axis text size, fits between neighbouring ticks along an estimated
  axis length (75% of the plot’s width, or height for a vertical axis,
  shared among facet columns or rows). The default labels are now
  [`pretty()`](https://rdrr.io/r/base/pretty.html)’s, as ggplot2 shows
  them: “2000”, “2002” for years, “Jan”, “Feb” for months, rather than
  full ISO dates. `date_breaks`, `breaks` and `date_labels` are used as
  given (`date_labels` is measured for the fit).

- Effect underlays
  ([`glow()`](https://r-vellum.github.io/vellumplot/reference/glow.md),
  [`outline()`](https://r-vellum.github.io/vellumplot/reference/outline.md),
  [`shadow()`](https://r-vellum.github.io/vellumplot/reference/shadow.md),
  [`motion()`](https://r-vellum.github.io/vellumplot/reference/motion.md))
  are keyed with their mark in animation keyframes (VR-34), so a halo
  fades in and out with its series or point instead of switching halfway
  and triggering the “cut rather than tween” warning.

- With vellum’s morphing (VR-37), a line or area whose number of points
  changes between states morphs;
  [`animate()`](https://r-vellum.github.io/vellumplot/reference/animate.md)’s
  warning and docs no longer list it as something that switches (only
  lines that cannot be morphed do).

- [`transition_reveal()`](https://r-vellum.github.io/vellumplot/reference/transition_reveal.md)
  with several series in one line, path, area, ribbon or step layer no
  longer draws a spike at the line end (VP-94): each series’ leading
  point is interpolated toward that series’ own next row (and within its
  facet panel), whatever the row order. The grouping lookup evaluated
  the wrong object and found no groups, so every series’ lead aimed at
  whichever row came next in `along`.

- [`transition_reveal()`](https://r-vellum.github.io/vellumplot/reference/transition_reveal.md)
  reveals the data along `along`, as gganimate does (VP-81). It used to
  ignore `along` and wipe a clip across the panel left to right,
  background and gridlines included: a spiral wiped by x, a
  [`coord_flip()`](https://r-vellum.github.io/vellumplot/reference/coord_cartesian.md)
  series wiped along the value axis and a reversed scale showed its
  newest data first. Each frame now shows the rows whose `along` has
  been reached – points appear as they are reached, and a line, path,
  area, ribbon or step grows through its rows with an interpolated
  leading point – on scales frozen over the whole data, with the
  background, grid, axes and legends drawn whole throughout. `along` may
  be numeric, Date or POSIXct. Each frame is its own keyframe, so
  [`animate()`](https://r-vellum.github.io/vellumplot/reference/animate.md)
  compiles `nframes` scenes (about 6 s for 100 frames of a 240-row time
  series).

- [`animate()`](https://r-vellum.github.io/vellumplot/reference/animate.md)
  tweens marks by data identity, as gganimate matches by group (VR-32).
  Each mark is keyed by its `data_id`, else its `group` (or the
  combination of the layer’s discrete mapped aesthetics), then its order
  within that group; lines and areas by their group. Reordered or
  missing rows no longer blend unrelated marks into muddy colours, a bar
  race sorted by rank slides its bars between ranks in their own
  colours, and a colour group present in only one state fades in or out
  instead of cutting the whole transition. The cut warning now fires
  only for what truly cannot be matched (a line whose number of points
  changes). Needs vellum 0.13.0.9000.

- [`animate()`](https://r-vellum.github.io/vellumplot/reference/animate.md)
  now warns, once, when adjacent states cannot tween mark for mark – a
  state that adds or drops a colour group, or a line whose number of
  points changes – naming the states. Such a transition now cuts to the
  next state halfway through instead of never showing it (VR-26, VR-27;
  the engine fix is in vellum). Needs vellum 0.13.0.9000.

- [`transition_time()`](https://r-vellum.github.io/vellumplot/reference/transition_time.md)
  no longer drops a keyframe’s rows for integer times whose text form
  differs from the double’s, such as `100000L` versus `"1e+05"` (VP-77).

- `animate(nframes =)` must be a positive whole number; `2.5` used to be
  floored silently (VP-78).

- Fractional `fps` (12.5, 0.5) is now written exactly instead of being
  rounded to a whole number (VL-15, in vellum).

- Legends no longer list unused factor levels (VP-91). As in ggplot2, a
  discrete colour, fill, shape, linetype or pattern scale drops the
  levels no row uses, and the palette goes to the levels that remain
  (two used levels of four get the palette’s first two colours). A level
  used in only some facet panels stays. The discrete colour/fill scales
  (`_discrete()`, `_manual()`, `_hue()`, `_brewer()`, `_viridis_d()`,
  `_grey()`, `_ordinal()`),
  [`scale_shape()`](https://r-vellum.github.io/vellumplot/reference/scale_shape.md),
  [`scale_linetype()`](https://r-vellum.github.io/vellumplot/reference/scale_linetype.md)
  and their `_manual()` forms gain `drop = FALSE` to keep every level;
  `limits` still decide the levels.

### Documentation

- `inst/examples/28-animation.R`: part 2 now animates telephones by
  region (the same seven bars every year) so the bars visibly grow, and
  part 3 is a 12-phase wave with 10 frames per step, so every frame
  moves (VP-79). The
  [`animate()`](https://r-vellum.github.io/vellumplot/reference/animate.md),
  [`ease_aes()`](https://r-vellum.github.io/vellumplot/reference/ease_aes.md)
  and
  [`anim_save()`](https://r-vellum.github.io/vellumplot/reference/anim_save.md)
  examples use data with the same marks in every state, and
  [`animate()`](https://r-vellum.github.io/vellumplot/reference/animate.md)
  documents when states cut.

### Tests

- New mid-transition tests render the in-between frames for unequal
  counts, colour groups appearing and disappearing, changing vertex
  counts, changing text, two animated SVGs’ CSS isolation and fps timing
  (VP-80). The reordered-rows identity case (VR-32) is recorded as a
  skipped test.

## vellumplot 0.18.1

### Bug fixes

- A line, path or step mapped to a continuous colour that holds constant
  within each series (`mark_path(group = id, color = level)` on contour
  lines) draws each series as one plain path in its colour. It used to
  draw one segment record per vertex pair: 91 volcano contours went from
  9,097 records and 18.2k points to 91 records and 9.2k points. A series
  whose colour does vary is still coloured per segment (VP-76).

- Two composition cells that condition the same aesthetic on the same
  selection (`hconcat(p1, p2)`, each
  `color = condition("s", ..., if_false)`) no longer share a condition
  tag, so in vellumwidget each cell’s non-members take their own cell’s
  `if_false`, not the last cell’s. A tag that two cells share takes the
  cell id, `"cell-<k>:<sel>:<aes>"` (with any `"@<layer>"` suffix kept),
  in the elements and in
  [`interaction_model()`](https://r-vellum.github.io/vellumplot/reference/interaction_model.md);
  tags no other cell shares are unchanged (VP-75).

- A per-row `if_false` of a `color` or `fill` condition
  (`color = condition(sel, g, col)`) is carried to the host as colours:
  a column of the scale’s levels (or numbers, on a continuous scale) is
  taken through that scale, as `if_true` is, and any other value is read
  as a colour (`NA`, the theme dim, when it is not one). It used to be
  the raw column, which a host could not paint.
  [`?condition`](https://r-vellum.github.io/vellumplot/reference/condition.md)
  documents per-row `if_false` columns (VW-46).

## vellumplot 0.18.0

- Requires vellum (\>= 0.13.0).

### New features

- An interactive
  [`mark_flow_map()`](https://r-vellum.github.io/vellumplot/reference/mark_graph.md)
  keys its branches, so flows get hover, tooltips and selection in
  vellumwidget. A branch reaching a vertex the root has an edge to
  stands for that edge: it carries the edge’s two endpoints (the node
  keys, so
  [`select_neighbours()`](https://r-vellum.github.io/vellumplot/reference/select_neighbours.md)
  highlights a node’s flows), the edge’s key as `join`, and a key of its
  own (the edge key with a `flow` suffix) that never collides with the
  edge drawn by
  [`mark_edges()`](https://r-vellum.github.io/vellumplot/reference/mark_graph.md).
  A trunk merging several flows gets a key but no endpoints. The default
  tooltip names the root, the vertex the flow reaches and the flow; a
  layer `tooltip` replaces it. Faceted and composed plots prefix the
  keys and endpoints as they do for nodes and edges. A static render is
  unchanged (VP-71).

### Bug fixes

- Two layers that condition the same aesthetic on the same selection (a
  point layer and a text layer, each
  `color = condition(sel, ..., if_false)`) no longer share a condition
  tag. Each such layer’s elements and its
  [`interaction_model()`](https://r-vellum.github.io/vellumplot/reference/interaction_model.md)
  condition carry `"<sel>:<aes>@<layer>"`, so in vellumwidget a
  non-selected point takes its own layer’s `if_false`, not the text
  layer’s. Conditions also carry their `tag` in
  [`interaction_model()`](https://r-vellum.github.io/vellumplot/reference/interaction_model.md).
  Tags that no other layer shares stay `"<sel>:<aes>"` (VP-72).

- Legend keys of filled marks now take the layer’s alpha, as ggplot2’s
  keys do. A
  [`mark_density()`](https://r-vellum.github.io/vellumplot/reference/mark_tile.md)
  key draws its fill at the default `alpha = 0.8` (VP-66) and keeps an
  outline opaque, as the curve does, and a set `alpha` on
  [`mark_density()`](https://r-vellum.github.io/vellumplot/reference/mark_tile.md),
  [`mark_area()`](https://r-vellum.github.io/vellumplot/reference/mark_area.md),
  [`mark_ribbon()`](https://r-vellum.github.io/vellumplot/reference/mark_area.md),
  [`mark_bar()`](https://r-vellum.github.io/vellumplot/reference/mark_point.md),
  [`mark_histogram()`](https://r-vellum.github.io/vellumplot/reference/mark_histogram.md),
  [`mark_tile()`](https://r-vellum.github.io/vellumplot/reference/mark_tile.md),
  [`mark_boxplot()`](https://r-vellum.github.io/vellumplot/reference/mark_boxplot.md),
  [`mark_violin()`](https://r-vellum.github.io/vellumplot/reference/mark_violin.md)
  and the other filled marks reaches their keys. Before, the keys were
  opaque. A mapped `alpha` still draws its own legend and
  `guide_legend(override.aes = list(alpha = ))` still wins (VP-67).

- Point and line legend keys now take a constant layer alpha too, as
  ggplot2’s `draw_key_point()` and `draw_key_path()` do:
  `mark_point(color = g, alpha = 0.4)` draws see-through colour keys,
  and so do the size, shape, line-type and line-width keys of a layer
  with a set `alpha`, a merged legend’s keys, and the keys of
  `mark_edges(edge_alpha = )` and `mark_nodes(alpha = )`. Each key reads
  the layer that draws its glyph (a point layer for a point key). A
  mapped `alpha` still draws its own legend, `override.aes` still wins,
  and a
  [`mark_smooth()`](https://r-vellum.github.io/vellumplot/reference/mark_histogram.md)
  key stays opaque, since its `alpha` is the band’s and the fitted line
  is opaque (VP-70).

- A
  [`mark_flow_map()`](https://r-vellum.github.io/vellumplot/reference/mark_graph.md)
  in a graph faceted by a vertex attribute now draws, in each panel,
  only the edges whose two endpoints are both among the panel’s nodes,
  with those edges’ own weights, as
  [`mark_edges()`](https://r-vellum.github.io/vellumplot/reference/mark_graph.md)
  has since VP-64. A panel without the `root` draws no flow. Before,
  every panel drew the whole flow map (VP-68).

## vellumplot 0.17.1

- Requires vellum (\>= 0.12.0).

### Performance

- Faceting assigns rows to panels, and marks split rows into style
  groups, per distinct value instead of per row (VP-69): the level
  order, labels and panel rows are worked out once per facet value (or
  style tuple), and each panel’s rows come from one
  [`split()`](https://rdrr.io/r/base/split.html) instead of a comparison
  over every row per panel. Building a 200,000-point scatter with
  [`facet_wrap()`](https://r-vellum.github.io/vellumplot/reference/facet_wrap.md)
  (4 panels) as a raster widget went from 1.46 s to 1.18 s. Scenes are
  unchanged.

- Interactive marks carry their element meta (tooltips, legend
  membership, interval values, …) as columns, a data frame with one row
  per element, instead of a list with one record per element.
  [`vellum::scene_model()`](https://r-vellum.github.io/vellum/reference/scene_model.html)
  returns the same records as before, and vellumwidget reads the columns
  directly, so a large keyed plot no longer builds a record per point
  (VR-19). Needs vellum 0.11.1.9000 or later.

## vellumplot 0.17.0

### Behaviour changes

- **Behaviour change:** an unmapped
  [`mark_area()`](https://r-vellum.github.io/vellumplot/reference/mark_area.md),
  [`mark_ribbon()`](https://r-vellum.github.io/vellumplot/reference/mark_area.md),
  [`mark_density()`](https://r-vellum.github.io/vellumplot/reference/mark_tile.md),
  [`mark_tile()`](https://r-vellum.github.io/vellumplot/reference/mark_tile.md)
  or
  [`mark_raster()`](https://r-vellum.github.io/vellumplot/reference/mark_tile.md)
  now fills with ggplot2’s default for areas, ribbons and tiles,
  `col_mix(ink, paper, 0.2)` from the theme’s
  [`element_geom()`](https://r-vellum.github.io/vellumplot/reference/element_geom.md):
  `"grey20"` on a light theme, instead of `"grey50"`. The old grey was
  the colour of
  [`theme_dark()`](https://r-vellum.github.io/vellumplot/reference/theme_gray.md)’s
  panel, so a default area or density disappeared into it. Light-theme
  plots with these marks now draw them darker, matching
  [`ggplot2::layer_data()`](https://ggplot2.tidyverse.org/reference/ggplot_build.html)
  on `theme_grey()` and
  [`theme_dark()`](https://r-vellum.github.io/vellumplot/reference/theme_gray.md).
  ggplot2’s `geom_density()` is unfilled by default;
  [`mark_density()`](https://r-vellum.github.io/vellumplot/reference/mark_tile.md)
  keeps its filled curve and fills it like an area (VP-60).

- **Behaviour change:**
  [`mark_density()`](https://r-vellum.github.io/vellumplot/reference/mark_tile.md)
  now draws its fill at `alpha = 0.8` by default, so a single curve
  reads lighter than VP-60’s solid grey20 and overlapping groups (`fill`
  mapped) no longer hide the ones behind them. An `alpha` you set
  (including `alpha = 1`) or map still wins, and an outline (a `color`
  beside a `fill`) stays opaque. ggplot2’s `geom_density()` is unfilled,
  so there is no ggplot2 default to match here (VP-66).

- **Behaviour change:** `position = "jitterdodge"` jitters as ggplot2’s
  [`position_jitterdodge()`](https://r-vellum.github.io/vellumplot/reference/position.md)
  does: by default 40% of the resolution divided by (the most groups at
  any x + 2) each way, and not at all vertically. Before, it jittered
  40% of the dodged slot sideways (0.15 instead of 0.1 of a category
  with two groups) and 40% of the y resolution up and down. A
  [`position_jitterdodge()`](https://r-vellum.github.io/vellumplot/reference/position.md)
  built with the constructor already had no vertical jitter (VP-63).

### Bug fixes

- More of the colours vellumplot draws on its own now follow a dark
  theme’s
  [`element_geom()`](https://r-vellum.github.io/vellumplot/reference/element_geom.md)
  ink, paper and accent, as the mark defaults have since VP-58: legend
  keys for missing values (`NA`) and the pattern-key border, the nested
  size legend’s leader lines,
  [`vsparkline()`](https://r-vellum.github.io/vellumplot/reference/vsparkline.md)
  (its line and bars `col_mix(ink, paper, 0.3)`, its highlight dots and
  win bars the accent), including a sparkline added with
  `annotate("sparkline")`,
  [`vhierarchy()`](https://r-vellum.github.io/vellumplot/reference/vhierarchy.md)
  (cell borders and the root label; branch shades fade toward the
  paper), the
  [`vchord()`](https://r-vellum.github.io/vellumplot/reference/vchord.md)
  ring borders and labels,
  [`mark_node_pie()`](https://r-vellum.github.io/vellumplot/reference/mark_graph.md)
  wedge borders, leader lines to repelled labels, and the
  [`outline()`](https://r-vellum.github.io/vellumplot/reference/outline.md)
  effect, which now defaults to the paper colour. So
  [`theme_cyberpunk()`](https://r-vellum.github.io/vellumplot/reference/theme_gray.md)
  no longer draws black chord labels on its black canvas.
  `vsparkline(color, point_color, win_color)`, `mark_node_pie(color)`
  and `outline(color)` now default to `NULL` (the theme’s colour). Light
  themes draw exactly as before (VP-61).

- Per-panel facet legends placed above or below the panels (a theme’s
  `legend.position = "top"` / `"bottom"`) are now collected into one
  plot legend, with a message, when they would leave the panels shorter
  than 25 mm on the page. VP-59 did this only for legends beside the
  panels and only checked the panel width (VP-62).

- A composition’s collected legend (`guides = "collect"`) now goes where
  the composition theme’s `legend.position` puts it, as in patchwork:
  `wrap_plots(a, b) |> theme(legend.position = "bottom")` draws it in a
  row below the plots, spanning their panels. `"left"` and `"top"` work
  the same way, and `"none"` drops it. Before, it always went in a
  column on the right (VP-62).

- `position_dodge(preserve = "single")` in a faceted plot now sizes
  every panel’s bars from the x with the most groups across the whole
  layer, as ggplot2 does. Before, each panel counted only its own
  groups, so a panel with at most two groups drew wider bars than one
  with three (VP-63).

- A faceted interactive graph plot
  ([`vgraph()`](https://r-vellum.github.io/vellumplot/reference/vgraph.md)
  with
  [`facet_wrap()`](https://r-vellum.github.io/vellumplot/reference/facet_wrap.md))
  keys each panel’s nodes and edges uniquely (`"p1-2:v1"`), with the
  vertex name as the cross-panel `join`. Before, edges repeated in every
  panel had the same keys. Edge endpoints now carry the same prefix as
  the node keys, also in compositions, where neighbour highlighting
  matched no node before (VP-63).

- A graph plot faceted by a vertex attribute
  ([`vgraph()`](https://r-vellum.github.io/vellumplot/reference/vgraph.md)
  with
  [`facet_wrap()`](https://r-vellum.github.io/vellumplot/reference/facet_wrap.md)
  or
  [`facet_grid()`](https://r-vellum.github.io/vellumplot/reference/facet_wrap.md))
  now draws in each panel only the edges whose two endpoints are both
  among that panel’s nodes, as ggraph’s `facet_nodes()` does.
  [`mark_edges()`](https://r-vellum.github.io/vellumplot/reference/mark_graph.md),
  [`mark_edge_text()`](https://r-vellum.github.io/vellumplot/reference/mark_graph.md)
  and
  [`mark_edge_bundle()`](https://r-vellum.github.io/vellumplot/reference/mark_graph.md)
  used to draw the whole edge table in every panel, with edges ending at
  nodes drawn in another panel. Each kept edge is now also capped at its
  own endpoints’ node sizes; before, a faceted panel looked them up by
  position and could cap an edge at another node’s radius. An edge keeps
  its key’s row number from the whole edge table, so its `join` is the
  same as in the unfaceted plot (VP-64).

- On
  [`theme_dark()`](https://r-vellum.github.io/vellumplot/reference/theme_gray.md),
  [`mark_hex()`](https://r-vellum.github.io/vellumplot/reference/mark_tile.md)
  with its count fill turned off (`fill = NULL`) and
  [`vwaffle()`](https://r-vellum.github.io/vellumplot/reference/vwaffle.md)’s
  fallback cell fill no longer draw grey50 on the theme’s grey50 panel.
  When the default grey is that close to the panel, they fill with
  `col_mix(ink, paper, 0.2)` (`"grey20"`), the area fill. This differs
  from ggplot2, whose `geom_hex()` draws grey50 there. The colourbar and
  coloursteps frames now follow the theme’s ink and paper
  ([`theme_cyberpunk()`](https://r-vellum.github.io/vellumplot/reference/theme_gray.md)
  draws them in its own mid grey). Light themes draw exactly as before
  (VP-65).

## vellumplot 0.16.0

### Behaviour changes

- **Behaviour change:** `position = "dodge"` now splits the width at
  each x between the groups present there, as ggplot2’s
  [`position_dodge()`](https://r-vellum.github.io/vellumplot/reference/position.md)
  does. Before, every x kept a slot for every group, so
  `mark_bar(x = factor(cyl), fill = factor(gear), position = "dodge")`
  left a gap for the missing gear-4 bar at `cyl = 8`; now that x shows
  two wider bars, centred. The default dodge width is now the bar width
  (90% of the band) instead of the whole band, so dodged bars touch, and
  a dodged box plot no longer leaves a gap between its boxes, both as in
  ggplot2. `position_dodge(preserve = "single")` keeps every element one
  group wide. Points now dodge with `position = "dodge"` too; before
  they were drawn undodged (VP-56).

- **Behaviour change:** a discrete `alpha`, `size` or `linewidth`
  mapping now groups a layer too, as ggplot2 groups by every discrete
  aesthetic. Before, `mark_line(x = wt, y = mpg, alpha = factor(am))`
  drew one line through all rows; now it draws one per `am` level, and
  stats (boxplots, densities, fits), stacks and dodges split the same
  way.
  [`mark_outlier_label()`](https://r-vellum.github.io/vellumplot/reference/mark_outlier_label.md)
  still judges outliers within colour / fill groups, so a discrete
  `alpha` or `size` there styles the labels without splitting the data
  (VP-57).

- **Behaviour change:** default element keys (for an interactive layer
  that declares no `data_id`) now always name the panel, the layer and
  the row, as `"p<row>-<col>:l<layer>:<row>"`: `"p1-1:l2:7"` is row 7 of
  layer 2 in the first (or only) panel. Composition cells keep their
  prefix in front (`"subplot-2:p1-1:l1:7"`, `"cell-1:p1-2:l1:7"`).
  Before, keys were plain row numbers, so two default-keyed layers
  shared them: in
  `mark_line(color = g) |> mark_point() |> select_point()` selecting a
  point also selected the line whose first row had the same number. Keys
  made for a tooltip-only layer also repeated across facet panels. Both
  are fixed, and the `"layer-<i>:"` prefix from 0.15.0 is gone (VP-55).
  Layers no longer link through matching row numbers: to link elements
  on purpose, give the layers the same `data_id =` (for example
  `data_id = g` on both the line and the points). The same datum drawn
  in several facet panels or composition cells still links across them
  through its `join` id.

### New features

- Themes now set the default colours of unmapped marks, as ggplot2’s
  [`element_geom()`](https://r-vellum.github.io/vellumplot/reference/element_geom.md)
  does: `theme(geom = element_geom(ink, paper, accent))`. Points, lines,
  text and error bars use `ink`, bars and areas a mix of `ink` and
  `paper`, box plot, violin and label backgrounds `paper`, smooths and
  contours `accent`; `element_geom(colour =, fill =)` override them all.
  [`theme_cyberpunk()`](https://r-vellum.github.io/vellumplot/reference/theme_gray.md)
  sets a light ink, so
  `vplot(mtcars) |> mark_point(x = wt, y = mpg) |> theme_cyberpunk()` no
  longer draws black points on its near-black panel, and legend keys of
  an unmapped colour follow suit. A
  [`theme_sketch()`](https://r-vellum.github.io/vellumplot/reference/theme_sketch.md)
  given its own `ink` / `paper` colours its marks with them. Light
  themes draw exactly as before; mapped scales and constant `color =` /
  `fill =` still win.
  [`mark_label()`](https://r-vellum.github.io/vellumplot/reference/mark_text.md)’s
  `fill` and the `color` / `fill` of
  [`mark_scalebar()`](https://r-vellum.github.io/vellumplot/reference/map_decorations.md)
  /
  [`mark_compass()`](https://r-vellum.github.io/vellumplot/reference/map_decorations.md)
  now default to the theme’s colours (white / black on light themes)
  (VP-58).

### Bug fixes

- In an aligned composition
  ([`wrap_plots()`](https://r-vellum.github.io/vellumplot/reference/concat.md),
  `|`, `/`) each sub-plot’s legends now sit on the side their guide asks
  for (`guide_legend(position = "bottom")` and co.) or, failing that,
  where the sub-plot’s `theme(legend.position = )` puts them: left,
  right, above or below its panel, or inside it. Before, every sub-plot
  legend went to a band on its right. Collected legends
  (`guides = "collect"`) gather them from every side (VP-59).

- Legends drawn beside each facet panel
  (`guide_legend(position = "panel")`, the default of an independent
  scale) are collected into the plot’s legend, titled `"title (panel)"`,
  when they would leave the panels narrower than 25 mm on the page, with
  a message saying so. Before, a small page could squeeze the panels to
  slivers (VP-59).

## vellumplot 0.15.1

- [`annotate()`](https://r-vellum.github.io/vellumplot/reference/annotate.md)
  layers no longer get default keys just because the plot declares a
  selection. A keyed annotation made the widget’s display list inexact,
  which switched off its zoomed canvas and detail tier for the whole
  plot (VW-24). An annotation with its own `data_id` or a
  [`condition()`](https://r-vellum.github.io/vellumplot/reference/condition.md)
  is still keyed.

- Compiling a big plot is faster (VR-16): per-element legend membership,
  element meta records and SVG-marker lookup are built column-wise
  instead of with a closure per point. A 200k-point scatter compiles in
  about 0.65 s instead of 1.1 s. Output is unchanged.

## vellumplot 0.15.0

### Behaviour changes

- **Behaviour change:** the legends of a scale resolved `"independent"`
  across facet panels (`resolve_scale(color = "independent")`, and size,
  alpha, shape, linetype, linewidth, pattern, fill) are now drawn beside
  each panel, titled with the scale title alone, instead of collected in
  the legend area as `"title (panel)"`.
  `guides(color = guide_legend(position = "right"))` (or any other side)
  collects them as before. A panel with no values of an independent
  discrete scale no longer shows an empty legend (VP-53).

- **Behaviour change:** a layer is now grouped by the interaction of all
  its discrete `color`, `fill`, `pattern`, `linetype` and `shape`
  mappings, as ggplot2 groups by every discrete aesthetic. Before, only
  the first of them formed the groups, so
  `mark_bar(fill = gear, color = am)` counted by `am` alone and dropped
  `fill` with a warning, and dodges, stacks and stats (densities, fits,
  boxplots) missed the other split. Now each (gear, am) pair is its own
  bar, box, curve or fit, ordered by the first aesthetic, then the next.
  [`mark_smooth()`](https://r-vellum.github.io/vellumplot/reference/mark_histogram.md)
  also draws a mapped `linetype`. A layer with a single discrete
  aesthetic (or one variable on several) groups as before (VP-52).

- **Behaviour change:** `scale_*_binned()` now bins like ggplot2 by
  default (`style = "extended"`): about `n` “nice” class boundaries
  inside the data range, the outer classes widened to whole bins,
  classes closed on the right (`(a, b]`), and a colour-vector `palette`
  sampled at each class’s centre. Before, it cut the data at quantiles
  and spread the colours evenly; that is still `style = "quantile"`.
  `scale_*_steps()` is now ggplot2’s two-colour binned scale (`low`,
  `high`, `n.breaks`, `limits`, …) rather than an alias of
  `scale_*_binned()`, and matches ggplot2’s breaks and colours (VP-49).

- **Behaviour change:**
  [`scale_size_manual()`](https://r-vellum.github.io/vellumplot/reference/scale_size.md)
  and
  [`scale_alpha_manual()`](https://r-vellum.github.io/vellumplot/reference/scale_alpha.md)
  on a numeric variable now error, as in ggplot2 (“Continuous values
  supplied to a discrete scale”), instead of keying every distinct
  number (VP-49).

- **Behaviour change:** `color` and `fill` are now separate scales, as
  in ggplot2. Each trains on its own channel’s values and draws its own
  legend; `scale_fill_*()` sets only the fill scale and
  `scale_color_*()` only the colour scale, so the two can be styled
  independently when both are mapped (before, both channels fed one
  pooled colour scale and the last scale declared won). The two legends
  merge into one when they show the same title and the same keys (one
  variable under one title), each key then filled by the fill scale and
  outlined by the colour scale; a colour bar and a fill bar of one
  variable fold into one bar when their palettes also match. In
  consequence: `labs(fill =)`, `guides(fill =)`, `lims(fill =)` and
  `resolve_scale(fill =)` address the fill scale only; a
  `scale_fill_*()` no longer recolours a `color` mapping (or the
  reverse); two layers mapping `color` and `fill` to variables of
  different type no longer clash; and a fill legend beside a separate
  colour legend tags its interactive keys `"fill:<level>"` (a lone fill
  legend keeps `"color:<level>"`). Plots that map only `color` or only
  `fill` render exactly as before (VP-48).

- **Behaviour change:**
  [`mark_contour_filled()`](https://r-vellum.github.io/vellumplot/reference/mark_contour.md)
  and
  [`mark_density_2d_filled()`](https://r-vellum.github.io/vellumplot/reference/mark_density_2d.md)
  now draw ggplot2’s lowest band, from the highest break at or below the
  field’s minimum (`0` for a density) to the first contour level, so the
  whole data grid is painted in the lowest colour as in
  `geom_contour_filled()`. Before, the region below the first level was
  left as panel background, and the fill scale started at the first
  level (VP-45).

### New features

- [`guide_legend()`](https://r-vellum.github.io/vellumplot/reference/guides.md),
  [`guide_colourbar()`](https://r-vellum.github.io/vellumplot/reference/guides.md)
  /
  [`guide_colorbar()`](https://r-vellum.github.io/vellumplot/reference/guides.md),
  [`guide_coloursteps()`](https://r-vellum.github.io/vellumplot/reference/guides.md),
  [`guide_bins()`](https://r-vellum.github.io/vellumplot/reference/guide_bins.md)
  and
  [`guide_bivariate()`](https://r-vellum.github.io/vellumplot/reference/guide_bivariate.md)
  gain `position =` (`"right"`, `"left"`, `"top"`, `"bottom"` or
  `"inside"`), as in ggplot2 3.5: it overrides
  `theme(legend.position = )` for that legend only, so one plot can
  carry legends on several sides (VP-53).

- The guide position `"panel"` draws a legend beside each facet panel:
  right of each panel by default, or on the side
  `theme(legend.position = )` names (left, above, below, or inside each
  panel), justified along the panel edge by `legend.justification`. Each
  column (or row) of panels gets a legend track sized to its largest
  legend, for
  [`facet_wrap()`](https://r-vellum.github.io/vellumplot/reference/facet_wrap.md)
  and
  [`facet_grid()`](https://r-vellum.github.io/vellumplot/reference/facet_wrap.md).
  Shared and per-panel legends mix in one plot (VP-53).

- `scale_*_stepsn()` gains `values =`, the positions of its `colours`
  along the ramp, as in ggplot2 (VP-49).

- [`bind_scale()`](https://r-vellum.github.io/vellumplot/reference/bind_scale.md)
  is now enacted by vellumwidget: brushing an overview view zooms every
  view bound to the brush to the brushed range, and clearing the brush
  resets the zoom (overview + detail, Vega-Lite’s
  `scale = list(domain = list(param = ...))`). It now checks that it
  names an interval selection that constrains the bound axis (F-15).

- [`select_interval()`](https://r-vellum.github.io/vellumplot/reference/select_interval.md)
  gains `bind = "scales"` (Vega-Lite’s `bind: "scales"`): the selection
  is the view’s own pan/zoom domain instead of a drawn brush, so zooming
  one view can drive
  [`bind_scale()`](https://r-vellum.github.io/vellumplot/reference/bind_scale.md)
  on another (linked zoom) or a
  [`condition()`](https://r-vellum.github.io/vellumplot/reference/condition.md)
  /
  [`filter_by()`](https://r-vellum.github.io/vellumplot/reference/filter_by.md)
  (F-15).

- Compositions
  ([`hconcat()`](https://r-vellum.github.io/vellumplot/reference/concat.md),
  [`vconcat()`](https://r-vellum.github.io/vellumplot/reference/concat.md),
  [`wrap_plots()`](https://r-vellum.github.io/vellumplot/reference/concat.md),
  `|`, `/`) now give each cell’s panels a unique name
  (`"cell-2-panel-1-1"`) and record the cell id in the panel `meta`. The
  panels of an aligned composition also carry the scale descriptors and
  pan group a single plot’s panel has, so a host can map their pixels to
  data and zoom them (axis-aware zoom, re-ticked axes). The interaction
  model tags each bind with its `cell`, and each selection with the
  `cells` that register it (F-15).

- [`scale_x_date()`](https://r-vellum.github.io/vellumplot/reference/scale_x_date.md),
  [`scale_x_datetime()`](https://r-vellum.github.io/vellumplot/reference/scale_x_date.md),
  [`scale_x_time()`](https://r-vellum.github.io/vellumplot/reference/scale_x_date.md),
  [`scale_x_binned()`](https://r-vellum.github.io/vellumplot/reference/scale_x_binned.md)
  and their `y` counterparts take `guide =`, like the continuous and
  discrete position scales:
  `scale_x_date(guide = guide_axis(n.dodge = 2))` staggers the month
  labels (VP-45).

- [`spec_to_vegalite()`](https://r-vellum.github.io/vellumplot/reference/spec_to_vegalite.md)
  exports free facet scales and
  [`resolve_scale()`](https://r-vellum.github.io/vellumplot/reference/resolve_scale.md)
  as the facet’s Vega-Lite `resolve` (`resolve.scale`, with
  `resolve.axis` for x / y and `resolve.legend` for the other
  aesthetics), and
  [`spec_from_vegalite()`](https://r-vellum.github.io/vellumplot/reference/spec_to_vegalite.md)
  reads a facet-level `resolve.scale` back. Before, the exporter ignored
  resolution, so free scales came out shared (VP-47).

- [`guide_bins()`](https://r-vellum.github.io/vellumplot/reference/guide_bins.md)
  draws the legend of a binned scale as ggplot2’s does: one key per bin,
  edge to edge, with the bin boundaries (not interval labels) on a small
  axis beside them; `show.limits = TRUE` also labels the outer limits.
  It works on
  [`scale_size_binned()`](https://r-vellum.github.io/vellumplot/reference/scale_size.md),
  `scale_alpha_binned()` and the binned colour scales, vertically and in
  a top / bottom legend (VP-45).

### Bug fixes

- Default element keys no longer coincide with user `data_id`s. A mark
  keyed by default (row position, or a line’s first row) got keys such
  as `"1"`, so in
  `mark_line(x = t, y = v) |> mark_point(x = t, y = v, data_id = t)` the
  line and the point with `t = 1` shared a key and were selected
  together. In a plot where any layer declares a `data_id`, default keys
  now carry their layer (`"layer-1:1"`); user `data_id`s, and the keys
  of plots without one, are unchanged (VP-54).

- An aligned composition
  ([`hconcat()`](https://r-vellum.github.io/vellumplot/reference/concat.md),
  [`vconcat()`](https://r-vellum.github.io/vellumplot/reference/concat.md),
  [`wrap_plots()`](https://r-vellum.github.io/vellumplot/reference/concat.md)
  of single-panel plots) now keeps the theme’s `plot.margin` around the
  figure, as a single plot does. Before, the first row’s panels touched
  the top edge and the last column’s the right edge (VP-50).

- Element keys no longer collide between the cells of a composition when
  a cell is faceted (or otherwise drawn as a whole plot rather than
  aligned). Such a cell names its panels `panel-r-c` like a lone plot,
  so two faceted cells both keyed marks `"panel-1-1:3"` and hovering or
  brushing one cell lit up the other. Their keys now start with the cell
  id (`"cell-2:panel-1-1:3"`), with the unprefixed row kept as the
  `join` id, as aligned cells’ keys start with `subplot-N`. Lone plots
  are unchanged (VP-51).

- ggplot2 plots no longer break when vellumplot is attached after
  ggplot2. ggplot2 looks default scales
  ([`scale_colour_continuous()`](https://r-vellum.github.io/vellumplot/reference/scale_color_continuous.md),
  …) and guides given by name (`guide = "legend"`) up along the search
  path, where it found vellumplot’s constructors of the same name. Those
  constructors now hand a call coming from ggplot2 back to ggplot2’s own
  (VP-49).

- A merged legend (colour + shape, size, alpha, …) of a filled mark now
  draws the mark’s constant outline or fill in its keys, as a lone
  colour legend has since 0.14.0 (VP-48).

- [`scale_fill_identity()`](https://r-vellum.github.io/vellumplot/reference/scale_color_identity.md)
  declared a colour scale instead of a fill scale (VP-48).

- `guide_axis(check.overlap = TRUE)` now also thins the labels of free
  facet scales (panel by panel), fixed-aspect plots
  ([`coord_fixed()`](https://r-vellum.github.io/vellumplot/reference/coord_cartesian.md),
  [`coord_sf()`](https://r-vellum.github.io/vellumplot/reference/coord_sf.md),
  `aspect.ratio`) and marginal plots; before, it silently kept every
  label there. Polar axes still keep every label (VP-45).

- [`position_dodge()`](https://r-vellum.github.io/vellumplot/reference/position.md)
  /
  [`position_dodge2()`](https://r-vellum.github.io/vellumplot/reference/position.md)
  on a horizontal
  [`mark_errorbar()`](https://r-vellum.github.io/vellumplot/reference/mark_boxplot.md),
  [`mark_linerange()`](https://r-vellum.github.io/vellumplot/reference/mark_boxplot.md)
  or
  [`mark_pointrange()`](https://r-vellum.github.io/vellumplot/reference/mark_boxplot.md)
  (`orientation = "y"`) now dodge the groups along y, the category axis,
  as a horizontal box plot does and as in ggplot2. Before, horizontal
  error bars were not dodged at all and a horizontal point-range’s
  points were shifted along the value axis (VP-45).

## vellumplot 0.14.1

### Bug fixes

- `add_marginal(group = TRUE)` fills each group’s histogram or density
  in its colour again. Since 0.14.0 made a `color` given with a `fill`
  an outline (VP-46), the marginals’ constant grey fill turned the group
  colours into thin outlines on grey.

## vellumplot 0.14.0

### Behaviour changes

- **Behaviour change:** a discrete colour scale now honours character
  `limits` (e.g. `lims(color = c("a", "b"))`): it covers just those
  levels, in that order, and other levels draw in the NA colour. Before,
  the limits of a discrete colour scale were ignored. Legend `labels` on
  a discrete colour scale may now be a function of the levels or a
  vector named by level (VP-43).

- **Behaviour change:** rows a position scale’s `oob = "censor"` puts
  outside its limits are now counted in the “Removed n rows containing
  missing values or values outside the scale range (layer k,
  `mark_x()`)” warning instead of vanishing silently, and – for the
  marks that draw one element per row, including boxplot, violin and
  smooth – they are removed before the layer’s statistic, as in ggplot2
  (VP-41).

- **Behaviour change:** on the filled marks a `color` given alongside a
  `fill` now outlines the shapes instead of overriding the fill, as in
  ggplot2: `mark_histogram(fill = "#3182bd", color = "white")` draws
  blue bars with white edges, where it used to draw white bars. This
  covers
  [`mark_bar()`](https://r-vellum.github.io/vellumplot/reference/mark_point.md),
  [`mark_histogram()`](https://r-vellum.github.io/vellumplot/reference/mark_histogram.md),
  [`mark_count()`](https://r-vellum.github.io/vellumplot/reference/mark_count.md),
  [`mark_area()`](https://r-vellum.github.io/vellumplot/reference/mark_area.md),
  [`mark_density()`](https://r-vellum.github.io/vellumplot/reference/mark_tile.md)
  (top edge only),
  [`mark_ribbon()`](https://r-vellum.github.io/vellumplot/reference/mark_area.md)
  (both edges),
  [`mark_tile()`](https://r-vellum.github.io/vellumplot/reference/mark_tile.md),
  [`mark_bin2d()`](https://r-vellum.github.io/vellumplot/reference/mark_tile.md),
  [`mark_hex()`](https://r-vellum.github.io/vellumplot/reference/mark_tile.md),
  [`mark_crossbar()`](https://r-vellum.github.io/vellumplot/reference/mark_boxplot.md)
  (box and middle line),
  [`mark_dotplot()`](https://r-vellum.github.io/vellumplot/reference/mark_violin.md),
  [`mark_pie()`](https://r-vellum.github.io/vellumplot/reference/mark_pie.md)
  and
  [`mark_donut()`](https://r-vellum.github.io/vellumplot/reference/mark_pie.md),
  matching
  [`mark_rect()`](https://r-vellum.github.io/vellumplot/reference/mark_rect.md)
  and
  [`mark_polygon()`](https://r-vellum.github.io/vellumplot/reference/mark_polygon.md);
  the slab of
  [`mark_halfeye()`](https://r-vellum.github.io/vellumplot/reference/mark_halfeye.md)
  takes the `fill` and leaves `color` to the point-interval. A mapped
  `color` beside a constant `fill` outlines in the mapped colours. A
  lone `color` still fills, as before. Legend keys draw the constant
  outline (or the constant fill inside an outlined box) too, also for
  box plots, violins and ridgelines (VP-46).

### New features

- More ggplot2 scale constructors, with ggplot2’s argument names
  (VP-43):
  [`scale_shape_manual()`](https://r-vellum.github.io/vellumplot/reference/scale_shape.md),
  [`scale_linetype_manual()`](https://r-vellum.github.io/vellumplot/reference/scale_linetype.md),
  [`scale_size_manual()`](https://r-vellum.github.io/vellumplot/reference/scale_size.md)
  and
  [`scale_alpha_manual()`](https://r-vellum.github.io/vellumplot/reference/scale_alpha.md)
  (with `breaks`, `labels`, `limits` and `na.value`; shape and line-type
  `values` also take ggplot2’s numeric codes); `scale_*_hue()`,
  `scale_*_grey()` and `scale_*_ordinal()`; the binned
  `scale_*_steps2()`, `scale_*_stepsn()`, `scale_*_fermenter()` and
  `scale_*_viridis_b()`, which bin with ggplot2’s breaks (nice
  boundaries, right-closed classes) and take `oob`;
  [`scale_size_binned()`](https://r-vellum.github.io/vellumplot/reference/scale_size.md),
  [`scale_radius()`](https://r-vellum.github.io/vellumplot/reference/scale_size.md),
  [`scale_size_continuous()`](https://r-vellum.github.io/vellumplot/reference/scale_size.md),
  [`scale_size_discrete()`](https://r-vellum.github.io/vellumplot/reference/scale_size.md)
  /
  [`scale_size_ordinal()`](https://r-vellum.github.io/vellumplot/reference/scale_size.md),
  [`scale_alpha_discrete()`](https://r-vellum.github.io/vellumplot/reference/scale_alpha.md)
  /
  [`scale_alpha_ordinal()`](https://r-vellum.github.io/vellumplot/reference/scale_alpha.md),
  [`scale_shape_discrete()`](https://r-vellum.github.io/vellumplot/reference/scale_shape.md);
  and the position shortcuts
  [`scale_x_log10()`](https://r-vellum.github.io/vellumplot/reference/scale_x_continuous.md),
  [`scale_x_sqrt()`](https://r-vellum.github.io/vellumplot/reference/scale_x_continuous.md),
  [`scale_x_reverse()`](https://r-vellum.github.io/vellumplot/reference/scale_x_continuous.md)
  and their `y` forms. Each `colour` scale also has its `color` and
  `fill` spellings. `scale_*_manual()` for colour gains `breaks`,
  `labels`, `limits` and `na.value`, and
  [`scale_shape()`](https://r-vellum.github.io/vellumplot/reference/scale_shape.md)
  /
  [`scale_linetype()`](https://r-vellum.github.io/vellumplot/reference/scale_linetype.md)
  gain `breaks`, `labels`, `limits` and `na.value`.

- New
  [`guide_axis()`](https://r-vellum.github.io/vellumplot/reference/guide_axis.md)
  for the position axes, used as `guides(x = )` / `guides(y = )` or the
  new `guide` argument of
  [`scale_x_continuous()`](https://r-vellum.github.io/vellumplot/reference/scale_x_continuous.md),
  [`scale_y_continuous()`](https://r-vellum.github.io/vellumplot/reference/scale_x_continuous.md),
  [`scale_x_discrete()`](https://r-vellum.github.io/vellumplot/reference/scale_x_continuous.md)
  and
  [`scale_y_discrete()`](https://r-vellum.github.io/vellumplot/reference/scale_x_continuous.md):
  `n.dodge` staggers crowded labels over rows (or columns), `angle`
  rotates them, `check.overlap` drops labels that would collide,
  `minor.ticks` adds minor ticks and `cap` ends the axis line at the
  outermost breaks. The label gutter is measured with the dodging and
  rotation, so nothing clips. `guides(x = "none")` draws an axis without
  labels or ticks.
  [`guide_axis_logticks()`](https://r-vellum.github.io/vellumplot/reference/guide_axis.md)
  draws long, middle and short log10 ticks (F-17).

- [`mark_halfeye()`](https://r-vellum.github.io/vellumplot/reference/mark_halfeye.md)
  and
  [`mark_interval()`](https://r-vellum.github.io/vellumplot/reference/mark_halfeye.md)
  gain `orientation`, inferred as for box plots and violins: a discrete
  `y` with a continuous `x` draws horizontal intervals, with the slab
  above each one (VP-42).

- `scale_*_gradient()`, `scale_*_gradient2()`, `scale_*_gradientn()`,
  `scale_*_viridis_c()` and `scale_*_distiller()` gain `limits`, `oob`
  and `na.value` (and the gradients `breaks` / `labels`), as
  `scale_*_continuous()` has; the default `oob = NULL` keeps today’s
  behaviour (VP-41).

- [`mark_density_2d()`](https://r-vellum.github.io/vellumplot/reference/mark_density_2d.md)
  and
  [`mark_density_2d_filled()`](https://r-vellum.github.io/vellumplot/reference/mark_density_2d.md):
  2-D kernel density contours with ggplot2’s `geom_density_2d()`
  semantics (`h`, `adjust`, `contour_var`, one estimate per group);
  [`mark_quantile()`](https://r-vellum.github.io/vellumplot/reference/mark_quantile.md)
  draws quantile regression lines like `geom_quantile()` (needs
  quantreg);
  [`mark_errorbar()`](https://r-vellum.github.io/vellumplot/reference/mark_boxplot.md),
  [`mark_linerange()`](https://r-vellum.github.io/vellumplot/reference/mark_boxplot.md)
  and
  [`mark_pointrange()`](https://r-vellum.github.io/vellumplot/reference/mark_boxplot.md)
  gain `orientation` and draw horizontally when given `xmin`/`xmax` but
  no `ymin`/`ymax`, like `geom_errorbarh()` (F-16).

- New geometry marks matching ggplot2’s (F-16):
  [`mark_rect()`](https://r-vellum.github.io/vellumplot/reference/mark_rect.md)
  (corner bounds, now a documented layer mark rather than only
  `annotate("rect")`; `color` outlines alongside a `fill`),
  [`mark_polygon()`](https://r-vellum.github.io/vellumplot/reference/mark_polygon.md)
  (one polygon per group, holes via `subgroup`),
  [`mark_path()`](https://r-vellum.github.io/vellumplot/reference/mark_polygon.md)
  (connects rows in data order),
  [`mark_curve()`](https://r-vellum.github.io/vellumplot/reference/mark_segment.md)
  (`curvature`, `angle`, `ncp`) and
  [`mark_spoke()`](https://r-vellum.github.io/vellumplot/reference/mark_segment.md)
  (`angle` + `radius`).

- Independent non-position scales across facet panels:
  [`resolve_scale()`](https://r-vellum.github.io/vellumplot/reference/resolve_scale.md)
  now accepts `color` (`colour`, `fill`), `size`, `alpha`, `shape`,
  `linetype`, `linewidth`, `pattern` and the edge scales.
  `"independent"` trains that scale in each panel from the panel’s own
  data, and each panel gets its own legend, collected in the legend area
  and titled with the scale title and the panel’s strip text
  (`"hp (cyl: 4)"`). Shared scales keep their single legend, and the
  default (everything shared) is unchanged (F-8).

### Bug fixes

- Wrapped x tick labels reserve the height of the label that wraps to
  the most lines, not of the longest one, so a short-worded label no
  longer runs into the axis title (F-17).

- In a composition (`|`, `/`,
  [`wrap_plots()`](https://r-vellum.github.io/vellumplot/reference/concat.md)),
  each sub-plot now honours its own `theme(legend.position = "inside")`
  (or `c(x, y)`), drawing its legend over its panel instead of in a
  right-hand band, and `legend.position = "none"` hides that sub-plot’s
  legend. With `guides = "collect"` only the legends placed outside
  their panels are collected (VP-41).

- Filled contour bands
  ([`mark_contour_filled()`](https://r-vellum.github.io/vellumplot/reference/mark_contour.md),
  [`mark_density_2d_filled()`](https://r-vellum.github.io/vellumplot/reference/mark_density_2d.md))
  no longer flood the panel when a band spans two peaks: every band now
  closes along the edge of the density grid. Groups with too few points
  for a 2-D density (e.g. in a facet panel holding other groups) are
  skipped instead of failing the plot (F-16).

- A literal `xend`, `yend`, `xmin`, `xmax`, `ymin` or `ymax` (e.g.
  `mark_segment(xend = 5)`) is a coordinate again: it trains its axis
  and is drawn, rather than being taken for a constant style setting
  (F-16).

- [`as_spec()`](https://r-vellum.github.io/vellumplot/reference/as_spec.md)
  (and
  [`spec_to_json()`](https://r-vellum.github.io/vellumplot/reference/spec_to_json.md))
  serialize a facet’s declarative labeller: `label_value`, `label_both`,
  `label_wrap_gen(width)`, a named character vector, and
  [`as_labeller()`](https://r-vellum.github.io/vellumplot/reference/labellers.md)
  over a lookup table with one of those as its default. They round-trip
  through
  [`from_spec()`](https://r-vellum.github.io/vellumplot/reference/as_spec.md)
  /
  [`spec_from_json()`](https://r-vellum.github.io/vellumplot/reference/spec_to_json.md)
  and render the same strips. Only an arbitrary labeller function still
  raises the classed `vellumplot_unserializable` error (VP-44).

## vellumplot 0.13.0

### Behaviour changes

- **Behaviour change:** a discrete colour scale (`scale_*_manual()`,
  `scale_*_discrete()`, `scale_*_brewer()`, …) on a numeric variable now
  errors (“Continuous values supplied to a discrete colour scale”), as
  in ggplot2, instead of giving every distinct number its own colour
  (VP-11).

- **Behaviour change:** discrete position axes drop factor levels no row
  uses, as ggplot2 does by default; `scale_x_discrete(drop = FALSE)`
  keeps them (F-10).

- **Behaviour change:** `x = Inf` / `-Inf` (and `y`) on a continuous
  axis now sits on the panel edge, as in ggplot2, rather than being lost
  (VP-11).

- **Behaviour change:** a factor, character or logical mapped to `size`
  or `alpha` now trains a discrete scale, as in ggplot2. Before, a
  factor was trained as its integer codes (the legend read 1.0, 1.5, …
  3.0, never merged with a `colour` legend of the same variable, and the
  marks failed to draw) and a character failed outright. The levels now
  spread evenly over the output range (by area for size), the legend
  keys are the levels, and a discrete size or alpha legend merges with a
  colour or shape legend of the same title and levels
  ([\#220](https://github.com/r-vellum/vellumplot/issues/220)). As in
  ggplot2, an unordered variable warns that size or alpha “for a
  discrete variable is not advised”; an ordered factor does not.
  [`scale_size()`](https://r-vellum.github.io/vellumplot/reference/scale_size.md)
  and
  [`scale_alpha()`](https://r-vellum.github.io/vellumplot/reference/scale_alpha.md)
  `breaks` pick the levels the legend shows, and `range` sets the spread
  (VP-39).

- **Behaviour change:**
  [`guide_coloursteps()`](https://r-vellum.github.io/vellumplot/reference/guides.md)
  labels each bin boundary on its own, in the colourbar’s plain number
  style, so quantile breaks that span orders of magnitude read
  `0.0002, 0.066, 2.32, 193, 806` instead of all padded to the smallest
  one’s precision (`0.0002 ... 806.0000`) (VP-33).

- **Behaviour change:** the grammar lint rules (`single_level_scale`,
  `legend_overflow`) now check discrete shape, linetype and pattern
  scales as well as colour ones. They were meant to all along, but only
  a colour scale reported itself as discrete, so a one-level shape went
  unflagged. `guide_legend(reverse = TRUE)` now also reverses a pattern
  legend (R-14).

- **Stacks follow the group key, whatever aesthetic defines it
  (VP-38).** Without `group`, `color` or `fill`, a discrete `pattern`,
  `linetype` or `shape` now groups the layer. **Behaviour change:**
  `mark_bar(pattern = category, position = "stack")` now stacks in
  legend order (first level on top), as stacks grouped by `fill` have
  since the stack order change above. Before, a pattern-only layer was
  one group, so its stack ran in data order. Stats and dodges group by
  such an aesthetic too, as in ggplot2 (for example
  `mark_density(linetype = g)` draws one curve per `g`).

- **A violin or ridgeline fill that varies within a shape is dropped
  with a warning (VP-37).** Each violin (ridge, slab) is one polygon
  with one fill, so `mark_violin(fill = <continuous>)` painted every
  shape with its first row’s fill while the legend showed a gradient. As
  in ggplot2, whose violins are computed by a stat that drops such
  aesthetics, the varying `fill` (or `color`, `alpha`, …) is now dropped
  with a warning, and no legend is drawn for it. A continuous fill that
  is constant within each category is kept. (Areas and ribbons error
  instead, as ggplot2’s do.)

- **Stat edge cases follow ggplot2 (VP-22).**

  - **Behaviour change:** a stat layer with too few points (a density of
    one value, a smooth through one x, a hull of two points) or no
    finite values now warns and draws nothing, whether or not it is
    grouped. Before, an ungrouped layer aborted the whole plot while a
    grouped one only warned.
  - A plot whose data has zero rows draws an empty panel instead of
    reporting that it “needs an x and y encoding”. A plot that really
    maps no `x` (or no `y`) now says which axis is missing.
  - `mark_rug(x = )` (or `y =`) works on its own, with a blank axis for
    the unmapped direction.
  - The numeric stats (histogram, density, smooth, …) warn “Removed n
    rows containing non-finite values” for rows they leave out because
    an input is `Inf` or missing, as ggplot2’s stats do, instead of
    dropping them silently.

- **Small stat differences from ggplot2 are fixed (VP-23).**

  - **Behaviour change:**
    [`mark_count()`](https://r-vellum.github.io/vellumplot/reference/mark_count.md)’s
    `after_stat(prop)` is the share of the point’s group, so each
    colour’s bubbles sum to 1 (ggplot2’s `stat_sum()`). Before, it was
    the share of the whole layer.
  - The count stat behind
    [`mark_bar()`](https://r-vellum.github.io/vellumplot/reference/mark_point.md)
    now names its proportion `prop`, as ggplot2 does.
    `after_stat(density)` still works as an alias.
  - **Behaviour change:**
    [`mark_density()`](https://r-vellum.github.io/vellumplot/reference/mark_tile.md)
    evaluates the curve over the range of the layer’s data, as ggplot2
    does, instead of running on ~3 bandwidths past it. The x axis is no
    longer padded by the kernel’s tails, and every group’s curve spans
    the same x. The new `trim = TRUE` ends each group’s curve at its own
    data.
  - **Behaviour change:**
    [`mark_violin()`](https://r-vellum.github.io/vellumplot/reference/mark_violin.md)
    trims each violin to the range of its data by default, as ggplot2’s
    `geom_violin()` does. Use `trim = FALSE` for the old untrimmed
    outline.
  - **Behaviour change:** `mark_hull(expand =)` and
    `mark_node_hull(expand =)` grow each hull by a uniform margin with
    rounded corners, a fraction of the layer’s range on each axis,
    instead of scaling it about its centroid. A long thin hull now gets
    the same margin as a round one, and every hull in a layer gets the
    same margin whatever its size.
    [`mark_node_hull()`](https://r-vellum.github.io/vellumplot/reference/mark_graph.md)’s
    default `expand` is now `0.04`.

### New features

- **[`mark_histogram()`](https://r-vellum.github.io/vellumplot/reference/mark_histogram.md)
  bins like ggplot2.** It gains `binwidth`, `breaks`, `boundary`,
  `center` and `closed`, with ggplot2’s meaning: `breaks` gives the bin
  edges (bins may differ in width), `binwidth` the width, and `boundary`
  / `center` where the bins are aligned. The bin stat also computes
  `ncount` and `ndensity`, and the x axis now covers the outer bars’
  edges (F-10).

  **Behaviour change:** the default `bins = 30` now places bins as
  ggplot2 does, with the outer bins centred on the smallest and largest
  values (width `range / (bins - 1)`), instead of 30 bins from the
  minimum to the maximum. Counts now match `geom_histogram()` for the
  same `bins`.

- **New
  [`mark_freqpoly()`](https://r-vellum.github.io/vellumplot/reference/mark_histogram.md)**
  draws the bin counts as a frequency polygon, one line per group,
  padded with an empty bin at each end like ggplot2’s `geom_freqpoly()`.
  It takes the same binning arguments as
  [`mark_histogram()`](https://r-vellum.github.io/vellumplot/reference/mark_histogram.md)
  (F-10).

- **[`mark_summary()`](https://r-vellum.github.io/vellumplot/reference/mark_boxplot.md)
  draws ranges.** With `fun.data` (`"mean_se"`, `"mean_cl_normal"`,
  `"mean_sdl"`, `"median_hilow"`, or a function such as
  [`ggplot2::mean_se()`](https://ggplot2.tidyverse.org/reference/mean_se.html)),
  or with `fun.min` / `fun.max`, it summarises each category into a
  point and a range and draws a point range, like ggplot2’s
  `stat_summary()`. `fun.args` passes extra arguments. Without them it
  draws points as before (F-10).

- **Horizontal box plots and violins.**
  [`mark_boxplot()`](https://r-vellum.github.io/vellumplot/reference/mark_boxplot.md)
  and
  [`mark_violin()`](https://r-vellum.github.io/vellumplot/reference/mark_violin.md)
  gain `orientation`. By default it is inferred as in ggplot2: a
  discrete `y` with a continuous `x`
  (`mark_boxplot(x = mpg, y = factor(cyl))`) draws horizontal boxes /
  violins, and the axis is widened for the violin outline as for
  vertical ones. `orientation = "x"` or `"y"` forces either (F-10).

- [`facet_wrap()`](https://r-vellum.github.io/vellumplot/reference/facet_wrap.md)
  and
  [`facet_grid()`](https://r-vellum.github.io/vellumplot/reference/facet_wrap.md)
  take a `labeller` argument for the strip text, with ggplot2’s
  labellers:
  [`label_value()`](https://r-vellum.github.io/vellumplot/reference/labellers.md),
  [`label_both()`](https://r-vellum.github.io/vellumplot/reference/labellers.md)
  (`"cyl: 4"`), `label_wrap_gen(width)` for long values, and
  [`as_labeller()`](https://r-vellum.github.io/vellumplot/reference/labellers.md)
  for a lookup table (`c("0" = "automatic")`) or a function of the
  values. A named character vector or a plain function can be passed to
  `labeller =` directly. With several facet variables a strip shows one
  line per variable, centred, and the strip grows to fit (F-10).

- [`guide_bivariate()`](https://r-vellum.github.io/vellumplot/reference/guide_bivariate.md)
  labels the swatch edges with the class breaks
  [`bi_class()`](https://r-vellum.github.io/vellumplot/reference/bi_class.md)
  chose, along both axes, so the legend says which range each colour
  stands for (`labels = FALSE` turns them off; the swatches widen to fit
  them unless `key.size` is set). `guide_bivariate(rotate = TRUE)` turns
  the grid 45 degrees into a diamond, low-low at the bottom and
  high-high at the top. The “Scales and guides” article has a new
  bivariate section (VP-35).

- [`scale_x_discrete()`](https://r-vellum.github.io/vellumplot/reference/scale_x_continuous.md)
  /
  [`scale_y_discrete()`](https://r-vellum.github.io/vellumplot/reference/scale_x_continuous.md)
  gain `breaks` (the levels that get a tick), `labels` (a vector, a
  vector named by level, or a function) and `drop` (F-10).

- [`scale_x_continuous()`](https://r-vellum.github.io/vellumplot/reference/scale_x_continuous.md),
  [`scale_y_continuous()`](https://r-vellum.github.io/vellumplot/reference/scale_x_continuous.md),
  [`scale_color_continuous()`](https://r-vellum.github.io/vellumplot/reference/scale_color_continuous.md),
  [`scale_fill_continuous()`](https://r-vellum.github.io/vellumplot/reference/scale_color_continuous.md),
  [`scale_size()`](https://r-vellum.github.io/vellumplot/reference/scale_size.md)
  and
  [`scale_alpha()`](https://r-vellum.github.io/vellumplot/reference/scale_alpha.md)
  gain `oob`: `"censor"`, `"squish"`, `"keep"` or a `function(x, range)`
  such as
  [`scales::oob_squish_any()`](https://scales.r-lib.org/reference/oob.html),
  with `scales::oob_*()` semantics. The defaults are unchanged:
  positions and sizes keep out-of-limits values, colours squish them
  (F-10).

- Legends can sit inside the panels: `theme(legend.position = "inside")`
  with `legend.position.inside = c(x, y)` and `legend.justification`, or
  the older `legend.position = c(x, y)`. Positions are fractions of the
  panel area; the justification (a `c(x, y)` or words such as
  `c("right", "top")`) defaults to the position, so `c(1, 1)` tucks the
  legend into the top-right corner (F-10).

- `coord_cartesian(xlim =, ylim =)` (and the other coords’ limits) now
  zoom a discrete axis too, in level positions as in ggplot2:
  `xlim = c(2, 4)` shows the second to fourth levels (VP-11).

- [`spec_diagnose()`](https://r-vellum.github.io/vellumplot/reference/spec_diagnose.md)’s
  `$report` now also counts the rows a stat leaves out itself, in a new
  `stat` column: an infinite value in a histogram, density, smooth or
  2-D bin, or every row of a group too small for a density, smooth,
  ellipse or hull. The stats record which input rows they skip, and the
  report maps those back to the layer’s data across facet panels, so the
  count matches what the compile draws. Limits now follow each scale’s
  `oob`: a clipped or censored position, or a censored size, counts
  under `limits`. A second new column, `oob`, counts rows that are
  outside a scale’s `limits` but still drawn (a squished position, or a
  colour, fill, size, alpha or linewidth value that is clamped, given
  the NA colour or extrapolated). Those rows are not part of `dropped`,
  and each layer with any adds its own warning. The pre-compile check
  for a manual or discrete colour palette on a continuous variable is
  now an error, matching the compile, which refuses it (VP-36,
  [\#208](https://github.com/r-vellum/vellumplot/issues/208)).

- **Stat parameters are checked where you write them.** `bins`,
  `binwidth`, `adjust`, `span`, `level`, `height`, `segments` and `n` in
  [`mark_histogram()`](https://r-vellum.github.io/vellumplot/reference/mark_histogram.md),
  [`mark_hex()`](https://r-vellum.github.io/vellumplot/reference/mark_tile.md),
  [`mark_bin2d()`](https://r-vellum.github.io/vellumplot/reference/mark_tile.md),
  [`mark_dotplot()`](https://r-vellum.github.io/vellumplot/reference/mark_violin.md),
  [`mark_density()`](https://r-vellum.github.io/vellumplot/reference/mark_tile.md),
  [`mark_violin()`](https://r-vellum.github.io/vellumplot/reference/mark_violin.md),
  [`mark_ridgeline()`](https://r-vellum.github.io/vellumplot/reference/mark_violin.md),
  [`mark_halfeye()`](https://r-vellum.github.io/vellumplot/reference/mark_halfeye.md),
  [`mark_smooth()`](https://r-vellum.github.io/vellumplot/reference/mark_histogram.md),
  [`mark_ellipse()`](https://r-vellum.github.io/vellumplot/reference/mark_ellipse.md)
  and
  [`mark_contour()`](https://r-vellum.github.io/vellumplot/reference/mark_contour.md)
  are validated by the constructor, with an error naming the argument.
  Before, `bins = 0` crashed with “arguments imply differing number of
  rows”, `adjust = 0` with “‘bw’ is not positive”, and `level = 2` or
  `binwidth = -1` drew a wrong plot without complaint (VP-21).

### Bug fixes

- **Violins on a binned axis keep their shape (VP-30).** With
  [`scale_y_binned()`](https://r-vellum.github.io/vellumplot/reference/scale_x_binned.md),
  a violin’s density (and the axis room made for it) was estimated from
  the values snapped to their bin centres, giving a lumpy outline cut
  off at the outer centres. The density now uses the continuous values.

- An aesthetic whose values are all missing no longer draws a 0-1
  colourbar or size legend; a continuous scale with no data and no
  limits draws no legend (VP-11).

- A two-vertex graph on the default stress layout no longer warns “data
  length \[3\] is not a sub-multiple or multiple of the number of rows
  \[2\]”. The warning came from graphlayouts’ fixed two-vertex branch;
  [`vgraph()`](https://r-vellum.github.io/vellumplot/reference/vgraph.md)
  now returns that same layout itself (VP-40).

- Faceted interactive plots without a `data_id` no longer link marks
  across panels by accident. Their default element keys were row
  positions within each panel’s layer, so they repeated from panel to
  panel, and a hover, click or brush in one panel also lit up the marks
  at the same positions in the others. Default keys in a faceted plot
  are now `"<panel>:<row>"`, using the source row when the layer draws
  one element per input row, and that source row is carried as the
  element’s `join` id so a declarative selection still matches the same
  datum wherever it is drawn. Single-panel plots and declared `data_id`s
  are unchanged (VW-11).

- [`md()`](https://r-vellum.github.io/vellumplot/reference/md.md),
  [`vl_pattern()`](https://r-vellum.github.io/vellumplot/reference/vl_pattern.md),
  [`sketch()`](https://r-vellum.github.io/vellumplot/reference/sketch.md),
  [`linear_gradient()`](https://r-vellum.github.io/vellumplot/reference/gradients.md)
  and
  [`radial_gradient()`](https://r-vellum.github.io/vellumplot/reference/gradients.md)
  are now vellum’s own functions re-exported, not wrappers around them.
  They behave the same, but attaching vellum and vellumplot together (as
  [`library(vellumverse)`](https://rdrr.io/r/base/library.html) does) no
  longer reports them as conflicts.
  [`pdf_pages()`](https://r-vellum.github.io/vellumplot/reference/pdf_pages.md)
  and
  [`render_all()`](https://r-vellum.github.io/vellumplot/reference/render_all.md)
  differ from vellum’s (they take plots, and
  [`pdf_pages()`](https://r-vellum.github.io/vellumplot/reference/pdf_pages.md)
  splits a faceted plot into pages), so they stay, and their docs now
  say how they differ (VV-2).

### Internal

- Internal: a trained scale now records its scale type (`continuous`,
  `discrete`, `binned`, `identity`, …) in `type` for every aesthetic,
  where `kind` held the type for colour and position scales and the
  aesthetic name for the rest. The provenance scale-refs report the same
  `type` values as before (R-14).

## vellumplot 0.12.0

### New features

- **[`select_interval()`](https://r-vellum.github.io/vellumplot/reference/select_interval.md)
  brushes a data range.** `select_interval(name, encodings = "x")`
  declares an interval selection that a brush fills;
  [`condition()`](https://r-vellum.github.io/vellumplot/reference/condition.md)
  and
  [`filter_by()`](https://r-vellum.github.io/vellumplot/reference/filter_by.md)
  react to it the same way they react to a point selection. Membership
  is by data value: a host such as vellumwidget converts the brushed
  pixels to a data range through the panel’s scale and tests each
  element’s own values, so continuous (including log, sqrt and
  reversed), date, datetime and discrete axes all work, and a brush in
  one facet selects matching rows in every facet. `encodings` takes
  `"x"`, `"y"` or `c("x", "y")`. Plots with an interval selection now
  carry each keyed element’s data values on the brushed channels, and
  the panel axis descriptors gain `aesthetic` and, for discrete axes,
  `levels`. The interaction model records the selection as
  `{name, type: "interval", encodings}`. Static renders are unchanged.

  `encodings` defaults to `c("x", "y")`, the same rectangle brush as
  before. The old `on = "x" / "y" / "xy"` argument still works as an
  alias.

- **Bivariate choropleths with a 2-D legend.**
  [`bi_class()`](https://r-vellum.github.io/vellumplot/reference/bi_class.md)
  bins two numeric columns into `dim` classes each (quantile by default,
  or any
  [`scale_fill_binned()`](https://r-vellum.github.io/vellumplot/reference/scale_fill_binned.md)
  style) and adds one `"x-y"` class column. Mapping a fill or colour to
  that column colours it from a bivariate palette and draws the legend
  as a square grid of swatches, with the `x` variable along the bottom,
  the `y` variable up the side, and an arrow on each axis.
  [`scale_fill_bivariate()`](https://r-vellum.github.io/vellumplot/reference/scale_fill_bivariate.md)
  /
  [`scale_color_bivariate()`](https://r-vellum.github.io/vellumplot/reference/scale_fill_bivariate.md)
  choose the palette
  ([`bi_pal()`](https://r-vellum.github.io/vellumplot/reference/bi_pal.md):
  Stevens’ `"DkBlue"`, `"GrPink"`, `"DkViolet"` and `"Brown"`, at 2x2,
  3x3 or 4x4) and the axis titles, and
  [`guide_bivariate()`](https://r-vellum.github.io/vellumplot/reference/guide_bivariate.md)
  retitles the axes or resizes the swatches through
  [`guides()`](https://r-vellum.github.io/vellumplot/reference/guides.md).
  It works on
  [`mark_sf()`](https://r-vellum.github.io/vellumplot/reference/mark_sf.md)
  polygons and on ordinary marks. The classes are computed over the
  whole table, so facet panels share them. On an interactive plot each
  swatch is keyed to the features in its class, so hovering a swatch
  highlights them.

- **A mapped `linewidth` tapers smoothly along the line
  ([\#165](https://github.com/r-vellum/vellumplot/issues/165)).**
  [`mark_line()`](https://r-vellum.github.io/vellumplot/reference/mark_point.md)
  and
  [`mark_step()`](https://r-vellum.github.io/vellumplot/reference/mark_area.md)
  drew a mapped `linewidth` as one segment per span, each at the mean of
  its two endpoint widths, so the width jumped at every vertex and every
  series became a batch of separate path elements. Each series is now
  one `lines_grob(lwd_profile =)` stroke from vellum whose width varies
  linearly between the values at its vertices, so the taper is
  continuous and the series is a single element in
  [`vellum::scene_model()`](https://r-vellum.github.io/vellum/reference/scene_model.html),
  [`vellum::element_geometry()`](https://r-vellum.github.io/vellum/reference/element_geometry.html)
  and the SVG, keyed like a constant-width line. A series falls back to
  the old per-segment drawing where a tapered stroke cannot express it:
  a continuous colour (each segment keeps its own colour), a dashed or
  dotted `linetype`, a sketch theme, or a missing width.

- **[`spec_diagnose()`](https://r-vellum.github.io/vellumplot/reference/spec_diagnose.md)
  reports rows that will not be shown and catches spec mistakes before
  compiling.** vellumplot never deletes rows, so a row with a missing
  position, a value of zero or less on a log axis, or a value outside
  explicit scale limits used to disappear without a word.
  [`spec_diagnose()`](https://r-vellum.github.io/vellumplot/reference/spec_diagnose.md)
  now also takes a `PlotSpec`, and its result carries a `report` data
  frame with one row per layer counting those rows by reason (`missing`,
  `facet`, `transform`, `limits`). Each layer that loses rows adds a
  warning. Three checks now run before the dry-run compile: a facet
  variable missing from the plot data (an error) or from a layer’s own
  data (a warning, since that layer repeats in every panel); `color` and
  `fill` mapped to a continuous and a discrete variable although they
  share one legend (a named error in place of the generic compile
  failure); and a manual or discrete palette on a continuous colour
  channel, which turns every distinct number into its own category. The
  result now prints as a short summary.

### Bug fixes

- **Date axes take their breaks from the limits.** Default date and
  datetime breaks were picked from the data, so a month of data under
  `limits` of 2019 to 2022 crammed weekly ticks into that month and left
  the rest of the axis bare. Breaks now span the trained range, limits
  included. An all-`NA` Date column no longer aborts with “‘from’ must
  be a finite number”; the axis draws with no ticks, as in ggplot2
  (VP-8).

- **Theme text sizes cascade from `text`.**
  `theme(text = element_text(size = 20))` resized only the axis titles;
  axis text, legend text, strips and the plot title kept their own fixed
  sizes. The complete themes now size every text element relative to the
  `text` root, so the change reaches all of them. New
  [`rel()`](https://r-vellum.github.io/vellumplot/reference/rel.md)
  gives a size as a multiple of the inherited one
  (`theme(axis.text = element_text(size = rel(0.8)))`), and every
  complete theme takes `base_size` and `base_family`, as in ggplot2.
  Default sizes are unchanged. Colours set by a preset (grey axis text,
  for example) still win over a `text` colour, as in ggplot2 (VP-10).

- **A layer’s own data is faceted on the variables it has.** In
  `facet_grid(am ~ cyl)`, an annotation layer whose data had `am` but
  not `cyl` was drawn in all six panels. It now appears only in its `am`
  row, repeated across the `cyl` columns, as in ggplot2. A layer without
  any facet variable is still drawn in every panel. Facet levels are now
  the union over the plot data and every layer’s data, so a level that
  only a layer has gets its own panel instead of being dropped. The
  [`spec_diagnose()`](https://r-vellum.github.io/vellumplot/reference/spec_diagnose.md)
  warning for a missing facet variable now says which panels the layer
  is repeated in (VP-9).

- **[`mark_rule()`](https://r-vellum.github.io/vellumplot/reference/mark_point.md)
  draws each rule in its own colour.** A mapped `color`, `alpha` or
  `linetype` used to collapse to the first row, so every rule took one
  colour while the legend showed several. The rules are now split into
  style groups, as
  [`mark_abline()`](https://r-vellum.github.io/vellumplot/reference/mark_abline.md)
  styles each line.

- **Repelled labels survive missing values.** `mark_text(repel = TRUE)`
  and `mark_label(repel = TRUE)` crashed when any row had an `NA`
  position or label: the solver skips such labels, so its solution had
  fewer rows than the label grob and the offsets were recycled to the
  wrong length. Incomplete rows are now dropped before the labels are
  drawn, and the solved offsets are applied by element index.

- **Missing values are shown or reported, never dropped silently.** They
  now follow ggplot2 (VP-6):

  - A missing category on a discrete position is a trailing `"NA"`
    level, so its rows are drawn and
    [`mark_bar()`](https://r-vellum.github.io/vellumplot/reference/mark_point.md)
    counts them as an `NA` bar. Before,
    [`sort()`](https://rdrr.io/r/base/sort.html) dropped the level and
    the rows were emitted at `NaN`. Explicit discrete `limits` still
    decide what is shown. Colour, shape and the other discrete scales
    already drew `NA` in their `na_value` with an “NA” legend key, and
    still do.
  - A missing facet value gets its own trailing `"NA"` panel (last on
    each dimension of a grid). Before, its rows vanished:
    `facet_wrap(~cyl)` on data with three missing `cyl` values drew 29
    of 32 rows.
  - A row missing a continuous position (`x`, `y`, `xend`, `ymin`, …) is
    removed before the stat, with one warning per layer, “Removed n rows
    containing missing values”. Provenance no longer lists it as drawn.
    Lines and steps keep such rows as a gap, as before. (Areas and
    ribbons did not leave a gap until VP-162; see the development
    version.)
  - [`spec_diagnose()`](https://r-vellum.github.io/vellumplot/reference/spec_diagnose.md)
    counts exactly those removed rows as `missing`. Its report loses the
    `facet` column, since a missing facet value is now drawn, and it no
    longer repeats the compile warning.

- **An inset plot no longer resets the outer plot’s interaction
  context.** A sub-plot drawn inside a plot (`annotate("sparkline")`, or
  `annotate("grob")` with a plot) set the shared mark context for itself
  and left it that way, so the outer plot’s later panels lost their
  selection keys,
  [`filter_by()`](https://r-vellum.github.io/vellumplot/reference/filter_by.md)
  tags and page size. Each plot now saves the context it was called with
  and restores it when it returns (VP-12).

- **[`position_stack()`](https://r-vellum.github.io/vellumplot/reference/position.md)
  and
  [`position_fill()`](https://r-vellum.github.io/vellumplot/reference/position.md)
  stack like ggplot2.** Positive and negative heights now stack
  separately, away from zero, so `y = c(2, -1, 3)` at one x no longer
  draws overlapping spans. Every row at an x stacks, so bars or areas
  with no `fill`/`group` mapped pile up instead of all starting at zero.
  Grouped areas sampled at different x values are interpolated onto the
  union of their x values (as ggplot2’s `stat_align()` does) and stack;
  before, they were never stacked and overlapped. Under
  [`position_fill()`](https://r-vellum.github.io/vellumplot/reference/position.md)
  the negative stack fills `[-1, 0]`.

  **Behaviour change:** the stack order is reversed to match ggplot2.
  The first group level now sits on top and the last at the bottom, so
  the stack reads in the same order as the legend. Plots that relied on
  the old bottom-up order (including pie slices built from a stacked
  bar) draw their segments in the opposite order. A stacked label with
  `vjust = 1` on a negative bar now sits at its far (lower) end, as in
  ggplot2.

- **Legends merge on title and keys, as in ggplot2.** A colour and a
  size legend merged whenever their titles matched, so two variables
  under one
  [`labs()`](https://r-vellum.github.io/vellumplot/reference/labs.md)
  title drew one legend with the size keys painted in the wrong colours.
  Meanwhile colour and linetype mapped to the same variable drew two
  legends. Legends now merge only when they share the title and the same
  keys and labels, and any pair of keyed legends can merge: colour,
  shape, linetype, size, alpha and linewidth. A merged key draws a line
  when a linetype or line width is involved, a point for shape or size,
  or both (VP-7).

- **Provenance carries every trained scale.**
  [`plot_provenance()`](https://r-vellum.github.io/vellumplot/reference/plot_provenance.md)
  records listed scale-refs only for `x`, `y`, colour/fill, `size` and
  `shape`. A mapped `alpha`, `linetype`, `linewidth` or `pattern` now
  carries its scale-ref too, as do the edge colour, alpha and linetype
  channels of a graph. `linewidth` names the line-width scale on a line,
  step or segment and the edge-width scale elsewhere. The aesthetics
  that the scale trainer, the legend builder and provenance each listed
  separately now come from one internal registry.

- **Alt text names the drawn axes under
  [`coord_flip()`](https://r-vellum.github.io/vellumplot/reference/coord_cartesian.md).**
  The automatic description said “It plots y (vertical axis) against x
  (horizontal axis)” even when
  [`coord_flip()`](https://r-vellum.github.io/vellumplot/reference/coord_cartesian.md)
  drew x up the side. It now names the scale on each drawn axis,
  including the implicit “count” axis of a flipped bar chart. The
  description also follows a
  [`labs()`](https://r-vellum.github.io/vellumplot/reference/labs.md)
  alias the legend already honoured, so `labs(fill = "Cylinders")` on a
  fill mapping is “colour shows Cylinders” rather than the mapped
  expression. Axes, legends, alt text and the lint summary now read one
  titles record computed once per panel build, so they can no longer
  disagree about a title (VP-11).

## vellumplot 0.11.1

### Bug fixes

- **Violins, ridgelines and half-eyes draw cleanly on log and sqrt
  axes.** The density was estimated on the raw data and its support,
  which [`stats::density()`](https://rdrr.io/r/stats/density.html) pads
  by about three bandwidths, was then mapped through the scale. For data
  near zero that padding dips to or below zero, so a log10 or sqrt axis
  produced NaN outline vertices. The density is now estimated on the
  transformed values, as ggplot2 does, so every vertex is finite and the
  trained axis still covers the drawn shape. On a transformed axis the
  shape is now the density of the transformed values; identity axes draw
  exactly as before.

- **A widened density axis gets ticks over its tails.** The axis is
  widened to fit a violin’s or ridgeline’s tails, but the breaks had
  already been picked for the raw data range, so the tails ran past the
  last labelled tick. The breaks are now re-picked over the widened
  extent. Breaks you set yourself are left alone.

- **Tooltips and data keys follow stats that reorder or summarise
  rows.** `tooltip`, `data_id`, `hover_group`, `hover_color` and
  `selected_color` were still in pre-stat row order after a stat. A dot
  plot sorts its dots, so each dot showed another row’s tooltip and key.
  A bin2d or hex layer that happened to have as many cells as input rows
  keyed every cell with an unrelated row. These values now go through
  the same realignment as aesthetics. A row-preserving stat (dot plot,
  outlier label, window, series label, count) gives each element its own
  row’s value. A summarising stat (bin, bin2d, hex, density, smooth, …)
  keeps a value only if it is constant within each group
  (`tooltip = species` on a per-species density) or across the whole
  layer. Otherwise the value is dropped, because a summary element has
  no single row to take it from. If the `data_id` itself is dropped the
  elements stay unkeyed, but a key that was only the default row index
  is renumbered over the summary elements, so a constant tooltip still
  shows.

- **Provenance names each element’s own rows after a row-preserving
  stat.** A dot plot, outlier label, window or count layer used to key
  every element to the whole layer. Elements now map through the stat’s
  row order back to their own source rows, under facets and for a
  layer’s own `data =` too. A count bubble names every coincident row it
  merges.

- **The colourbar title no longer overlaps the top tick label.** Break
  labels are centred on their ticks, so a label at the end of a vertical
  colour bar hangs half a text line past it. The title band ended
  exactly at the bar top, so in
  `vplot(pressure) |> mark_line(x = temperature, y = pressure, color = pressure)`
  the title “pressure” ran into the “800” label. Vertical
  [`guide_colourbar()`](https://r-vellum.github.io/vellumplot/reference/guides.md)
  and
  [`guide_coloursteps()`](https://r-vellum.github.io/vellumplot/reference/guides.md)
  bars now leave half a label height above and below the bar, which also
  keeps the bottom label clear of the NA key. A horizontal bar is now
  long enough that adjacent labels never collide: an end label justified
  inward used to sit on top of its neighbour (“600800”).

- **A continuous fill on an area or ribbon errors clearly.**
  [`mark_area()`](https://r-vellum.github.io/vellumplot/reference/mark_area.md)
  and
  [`mark_ribbon()`](https://r-vellum.github.io/vellumplot/reference/mark_area.md)
  draw one polygon per series, and a polygon has a single fill. A
  continuous `fill` (or `color`, or `alpha`) that varied along a series
  was grouped like a discrete style, so the band shattered into one
  sliver polygon per vertex and mostly vanished. As in ggplot2 this now
  aborts, saying to map a discrete variable, set a `group`, or use a
  constant fill. A continuous value that is constant within each group
  (one value per `group`) is still drawn, one band per group.

- **`scale_*_brewer()` accepts ColorBrewer palette names.** Only
  [`grDevices::hcl.pals()`](https://rdrr.io/r/grDevices/palettes.html)
  names were recognised, so `scale_color_brewer(palette = "Set1")` (or
  `"Accent"`, `"Paired"`, `"Pastel2"`) aborted with “`palette`/`values`
  are not colours or a palette name”, and names shared with hcl
  (`"Blues"`, `"RdBu"`) drew hcl approximations. The brewer and
  distiller scales now draw the real ColorBrewer colours (via
  [`scales::pal_brewer()`](https://scales.r-lib.org/reference/pal_brewer.html))
  for all 35 sequential, diverging and qualitative palettes, sized to
  the number of levels. As in ggplot2 they also take `type` (to pick a
  palette by number) and `direction` (`scale_*_distiller()` defaults to
  `-1`). Other hcl names still pass through, and
  [`scale_color_discrete()`](https://r-vellum.github.io/vellumplot/reference/scale_color_continuous.md)
  /
  [`scale_color_continuous()`](https://r-vellum.github.io/vellumplot/reference/scale_color_continuous.md)
  also fall back to ColorBrewer for names hcl does not know.

## vellumplot 0.11.0

### New features

- **A `group` aesthetic.** Every mark now honours `group`, which says
  which rows form one series without styling them. It was accepted
  before but silently ignored, so a spaghetti plot drew one zig-zag
  through every row:

  ``` r

  d <- data.frame(t = rep(1:5, 3), y = c(1:5, 5:1, rep(3, 5)), id = rep(c("a", "b", "c"), each = 5))
  vplot(d) |> mark_line(x = t, y = y, group = id)   # three lines
  ```

  Grouping now has one rule, used by every stat, position and connected
  mark: an explicit `group` wins (`group = 1` makes the whole layer one
  group); otherwise the first *discrete* of `color`, `fill` groups.
  Connected marks (line, step, area, ribbon, smooth, text path) split by
  group first, then by style within a group. Stats run per group, and a
  grouped stat’s output keeps each group’s own colour, so
  `mark_smooth(group = id, color = treatment)` paints each fit by its
  treatment.
  [`spec_to_vegalite()`](https://r-vellum.github.io/vellumplot/reference/spec_to_vegalite.md)
  exports `group` as Vega-Lite’s `detail`.

### Bug fixes

- **Violins, ridgelines and half-eyes fit their axis on transformed
  scales and free facets.** The panel is widened to fit a density mark’s
  drawn footprint, but that footprint was measured in data units and
  merged into a domain that lives in transformed units: a violin on
  `scale_y_continuous(trans = "log10")` stretched the axis up to about
  10^41, and on `trans = "reverse"` the axis came out un-reversed. Free
  facet scales (`facet_wrap(scales = "free_y")`) skipped the widening
  entirely and clipped the density tails. The footprint now goes through
  the scale transform, keeps a reversed axis reversed, and is applied by
  the same code path for shared and free scales.

- **The colour scale now trains on `fill` values even when another layer
  maps `color`.** `color` and `fill` share one colour scale, but `fill`
  values only reached it when no layer mapped `color`. A tile layer
  filled by `z` under a point layer coloured by a subset of `z` trained
  on the points’ range alone and silently squished every tile below it
  onto one end of the ramp; a quantitative `fill` next to a discrete
  `color` got grey for every fill. The scale now pools values from every
  layer mapping either channel, and layers that disagree on whether the
  variable is quantitative abort with an error explaining that they
  share one scale (an explicit scale kind,
  e.g. [`scale_color_discrete()`](https://r-vellum.github.io/vellumplot/reference/scale_color_continuous.md),
  still settles it).

- **Dodge and stack work on every mark that can use them.** Positions
  used to apply only to bars and areas (and jitter to points), so
  `mark_errorbar(position = "dodge")` drew every error bar on the
  category tick, away from the dodged bars it belonged to, and
  `mark_text(position = "stack")` left labels at their raw heights. A
  shared draw-time step now dodges error bars, line/point ranges,
  cross-bars, text and labels onto exactly the slots dodged bars use,
  and stacking places points, text and labels inside their stacked bar.
  The new `position_stack(vjust =)` / `position_fill(vjust =)` pick
  where in the span a label sits:

  ``` r

  vplot(df) |>
    mark_bar(x = cat, y = n, fill = g) |>
    mark_text(x = cat, y = n, label = n, group = g, position = position_stack(vjust = 0.5))
  ```

- **Box plots, violins and slab-intervals split each category by
  group.**
  `vplot(mtcars) |> mark_boxplot(x = factor(cyl), y = mpg, fill = factor(am))`
  now draws two boxes per cylinder count, side by side, one per `am`. It
  used to draw one box per category, coloured by its first row, while
  the legend listed both levels. Sub-groups present at a category share
  its width (ggplot2’s dodge2), or keep a fixed slot each with
  `position = "dodge"`. Ridgelines overlay their sub-groups on the
  shared baseline.

- **Breaking: on box plots, violins and ridgelines, `color` strokes the
  outline and `fill` fills (ggplot2’s semantics).** A plot that maps
  only `color` used to come out filled in that colour. It now draws
  coloured outlines over the default fill (white boxes, grey violins and
  ridges), and its legend shows outlined keys. Map `fill` to get the old
  look. The outline is no longer hard-coded: it follows `color` and
  defaults to `"grey20"`. Violins and ridges used to be outlined in
  `"grey30"`.

- **Stats that reorder or summarise rows keep their colours aligned.** A
  stat that changes the row count or order used to hand its output the
  pre-stat colour vector, recycled with
  [`rep_len()`](https://rdrr.io/r/base/rep.html). Outputs were then
  painted from unrelated rows:

  - [`mark_dotplot()`](https://r-vellum.github.io/vellumplot/reference/mark_violin.md)
    sorts x, so its dots took the colours of the unsorted rows. With
    `x = c(5, 1, 3, 2, 4)` and `g = c("a", "b", "a", "b", "a")`, the dot
    at `x = 1` came out `"a"`.
  - [`mark_hex()`](https://r-vellum.github.io/vellumplot/reference/mark_tile.md),
    [`mark_bin2d()`](https://r-vellum.github.io/vellumplot/reference/mark_tile.md)
    and
    [`mark_contour()`](https://r-vellum.github.io/vellumplot/reference/mark_contour.md)
    /
    [`mark_contour_filled()`](https://r-vellum.github.io/vellumplot/reference/mark_contour.md)
    pooled every group into one binning or one kernel density, so
    `mark_contour(color = Species)` drew one KDE of all the points in
    arbitrarily coloured rings.

  Hex and 2-D bins are now counted per group on one shared grid, and 2-D
  densities are estimated per group over a shared window with shared
  levels. A dot keeps its own row’s aesthetics (dots stack by group
  within a bin). The outlier, series-label, count and window stats also
  carry aesthetics by row.

  After a stat, an aesthetic that varies *within* a group has no single
  value for a summarised row. It is now dropped with a warning instead
  of being drawn wrong, which is what ggplot2 does.
  `mark_smooth(color = hp)` therefore fits one uncoloured curve, and
  `mark_bar(x = cyl, fill = hp)` (counted bars with a continuous fill)
  draws plain bars. A stat that leaves an aesthetic it cannot realign is
  caught by an internal consistency check rather than silently recycled.

- **A mark given a position it does not support errors.** `position` is
  now a formal argument of every `mark_*()`. On most marks it used to
  fall into `...` and turn into an inert constant aesthetic, so
  `mark_line(position = "dodge")` silently drew an undodged line. An
  unsupported position now errors, naming the mark and the positions it
  does support.

- **A line or step mapped to a continuous colour draws.**
  `mark_line(color = pressure)` split the line wherever the colour
  changed, which for a continuous colour is every vertex, so each piece
  was a single point and the panel came out empty. A continuous colour
  no longer splits a series: the line stays connected and each segment
  takes the colour of the mean of its two endpoint values (the rule a
  mapped `linewidth` uses). For the same reason a continuous colour no
  longer groups a stat: `mark_smooth(color = hp)` fits one curve, not
  one per distinct `hp` value.

## vellumplot 0.10.0

### New features

- **A flow map’s branches taper smoothly instead of stepping.**
  [`mark_flow_map()`](https://r-vellum.github.io/vellumplot/reference/mark_graph.md)
  drew each branch as a series of separate strokes, one per run of equal
  flow, so every width change landed on a join – round caps softened it
  but the staircase was there, and a `steiner` branch gathering
  tributaries could be a dozen strokes. Each branch is now a single
  tapering ribbon, built by the engine at render inside the panel
  viewport (`vellum`’s new `lines_grob(lwd_profile =)`), so the width
  varies continuously and is still a physical width that holds at any
  figure size.

  This only changes the picture for `type = "steiner"`, whose flow is
  per-vertex; a spiral tree’s flow is constant along each branch, so the
  old run-splitting always produced exactly one stroke there anyway.

  A `sketch =` flow map keeps one uniform stroke per branch: a sketched
  ribbon would jitter its outline rather than the pen that drew it,
  which is a different picture, so the two are not combined.

- **`linewidth` is a mappable aesthetic on
  [`mark_line()`](https://r-vellum.github.io/vellumplot/reference/mark_point.md),
  [`mark_step()`](https://r-vellum.github.io/vellumplot/reference/mark_area.md)
  and
  [`mark_segment()`](https://r-vellum.github.io/vellumplot/reference/mark_segment.md),
  with a new
  [`scale_linewidth()`](https://r-vellum.github.io/vellumplot/reference/scale_linewidth.md).**
  A line whose width follows the data – a river thickening downstream, a
  weighted flow, a tapering trend – now draws, and gets its own legend.

  ``` r

  vplot(pressure) |>
    mark_line(x = temperature, y = pressure, linewidth = pressure) |>
    scale_linewidth(range = c(0.5, 5))
  ```

  Each **segment** gets one constant width, the mean of its two endpoint
  values, so the width changes in visible steps at the vertices rather
  than tapering smoothly, and round joins do not perfectly fill a sharp
  corner. No backend can stroke the segments of one path at different
  widths in a single call, so a mapped `linewidth` also emits one path
  element per segment in SVG and PDF – worth knowing before mapping it
  over tens of thousands of rows. A **constant** `linewidth =` is
  untouched: still one stroke, byte for byte the same output.

  A missing (`NA`) width takes its segment’s width from whichever
  endpoint is known, so one missing value thins the line rather than
  erasing the two segments that meet at it; a segment with no known
  width at either end is dropped.

  Edges keep their own scale: a mapped `linewidth` on
  [`mark_edges()`](https://r-vellum.github.io/vellumplot/reference/mark_graph.md)
  still trains
  [`scale_edge_width()`](https://r-vellum.github.io/vellumplot/reference/scale_edge_width.md),
  independently of the line-width scale, so one plot can map edge width
  and line width to different variables. A mapped `linewidth` on a line
  therefore no longer draws a stray, purely decorative edge-width
  legend.

- **Breaking, minor: `guides(linewidth = )` and `lims(linewidth = )` now
  address the line-width scale, not the edge-width one.** `linewidth`
  previously canonicalised to `edge_width`, so on a
  [`vgraph()`](https://r-vellum.github.io/vellumplot/reference/vgraph.md)
  these two shortcuts reached a graph’s edges. Now that lines have their
  own width scale they address that instead, and on a graph they no
  longer affect the edges – silently, since a declared scale for an
  untrained aesthetic is simply unused. Use `guides(edge_width = )` /
  `lims(edge_width = )` for edges;
  [`scale_edge_width()`](https://r-vellum.github.io/vellumplot/reference/scale_edge_width.md)
  was always unambiguous and is unaffected.

- **`guide_colourbar(n.breaks = )` sets roughly how many ticks a
  continuous colour bar carries.** Previously the tick count was
  whatever the break algorithm chose, and the only way to change it was
  to name every break by hand.

  ``` r

  vplot(mtcars) |>
    mark_point(x = wt, y = mpg, color = hp) |>
    guides(color = guide_colourbar(n.breaks = 4))
  ```

  It is a target, not a promise: the ticks are re-derived over the bar’s
  range and the algorithm prefers round numbers near the count asked
  for, so `n.breaks = 4` may draw 3 or 5 rather than put a tick on
  23.33. An explicit `breaks =` on the scale names the values that get a
  tick and still wins, as does `labels =`, which is paired with those
  breaks.

  There is deliberately no `nbin` argument: the bar is one real gradient
  fill rather than a stack of rectangles approximating one, so it has no
  bands to count. A segmented bar is
  [`guide_coloursteps()`](https://r-vellum.github.io/vellumplot/reference/guides.md)
  on a binned scale, where the segments are the scale’s own bins.

### Animation

- **[`ease_aes()`](https://r-vellum.github.io/vellumplot/reference/ease_aes.md)
  can now ease each aesthetic on its own curve.** Alongside the
  positional `ease`, it takes `position`, `color` (or `colour`), `size`
  and `alpha`, each naming an easing of its own; anything left unset
  falls back to `ease`, so an existing `ease_aes("cubic-in-out")`
  renders exactly as before.

  ``` r

  # Bars settle into place gently while the fill crossfades at a steady rate.
  ease_aes("cubic-in-out", color = "linear")
  ```

  The classes cover: `position` — x/y and every coordinate-space
  quantity (bar widths, angles, path vertices, rotation); `color` —
  colour and fill; `size` — size, linewidth and radii; `alpha` —
  opacity, **including the fade of marks entering or leaving a state**,
  so easing `alpha` retimes entrances too. `position` also decides
  *when* discrete attributes flip, since those snap at the halfway
  point. x and y share one curve and cannot be split.

### Bug fixes

- **[`spec_from_json()`](https://r-vellum.github.io/vellumplot/reference/spec_to_json.md)
  reads back a spec that has a coord.** JSON has no integer type, so a
  whole number such as a coord’s default `start = 0` came back from
  `jsonlite` as an integer and `CoordSpec` rejected it – any `coord_*()`
  plot failed to round-trip through
  [`spec_to_json()`](https://r-vellum.github.io/vellumplot/reference/spec_to_json.md).
  Coords, the
  [`outline()`](https://r-vellum.github.io/vellumplot/reference/outline.md)
  /
  [`shadow()`](https://r-vellum.github.io/vellumplot/reference/shadow.md)
  /
  [`motion()`](https://r-vellum.github.io/vellumplot/reference/motion.md)
  effects, scale limits and breaks, and untagged mark params now decode
  whole numbers as doubles, and a round-trip renders the same plot.

- **Provenance row keys point at the right rows under facets and for
  layer data.**
  [`plot_provenance()`](https://r-vellum.github.io/vellumplot/reference/plot_provenance.md),
  [`provenance_join()`](https://r-vellum.github.io/vellumplot/reference/provenance_join.md)
  and
  [`provenance_payload()`](https://r-vellum.github.io/vellumplot/reference/provenance_payload.md)
  numbered rows within each facet panel, so every panel claimed rows
  `1, 2, 3, ...`; and a layer with its own `data =` was keyed into that
  data while the payload shipped the plot’s data. Rows are now indices
  into the whole table the layer reads. Each record carries a `source`
  (`"plot"` or `"layer:<i>"`), and
  [`provenance_payload()`](https://r-vellum.github.io/vellumplot/reference/provenance_payload.md)
  gains a `sources` block with the fields (and, with `values = TRUE`,
  the rows) of every table an element refers to. Its top-level `fields`
  / `data` still describe the plot data. Aggregating stats still key the
  whole layer, which under facets now means the panel’s rows.

- Clearer errors on a few edge cases:
  [`inset()`](https://r-vellum.github.io/vellumplot/reference/inset.md)
  validates its 0-1 fractional bounds (rejecting inverted / out-of-range
  coordinates that rendered a broken inset);
  [`repeat_()`](https://r-vellum.github.io/vellumplot/reference/repeat_.md)
  with an empty field vector,
  [`vgraph()`](https://r-vellum.github.io/vellumplot/reference/vgraph.md)
  on an empty graph, and a chord diagram with a negative flow now each
  report the actual problem instead of leaking an internal message.

- **[`mark_raster()`](https://r-vellum.github.io/vellumplot/reference/mark_tile.md)
  fails clearly on input it cannot draw.** A categorical x/y aborted
  with an opaque `'min' not meaningful for factors`, and an
  irregularly-spaced grid (e.g. x = 1, 2, 4) rendered with every cell
  silently misplaced. It now errors with a message pointing to
  [`mark_tile()`](https://r-vellum.github.io/vellumplot/reference/mark_tile.md)
  in both cases; numeric and evenly-spaced date/time grids are
  unaffected.

- **[`as_spec()`](https://r-vellum.github.io/vellumplot/reference/as_spec.md)
  no longer silently drops declarative interactivity or animation.** A
  plot carrying `select_*()` /
  [`filter_by()`](https://r-vellum.github.io/vellumplot/reference/filter_by.md)
  /
  [`bind_scale()`](https://r-vellum.github.io/vellumplot/reference/bind_scale.md),
  `transition_*()`, or
  [`inspect_source()`](https://r-vellum.github.io/vellumplot/reference/inspect_source.md)
  was serialized as if that state did not exist (leaving, e.g., a
  [`condition()`](https://r-vellum.github.io/vellumplot/reference/condition.md)
  encoding pointing at a vanished selection). These slots — which hold
  non-serializable tidy-eval quosures — are now **refused** with the
  same classed `vellumplot_unserializable` error as the other
  unsupported state, matching the documented contract.

- **Ordered factors and POSIXct time zones now survive a spec
  round-trip.** An ordered factor came back unordered (so
  [`spec_fields()`](https://r-vellum.github.io/vellumplot/reference/spec_fields.md)
  mislabelled it nominal instead of ordinal); a timestamp’s display zone
  was forced to UTC. Both are now preserved (the instant was always
  correct).

- **[`spec_to_vegalite()`](https://r-vellum.github.io/vellumplot/reference/spec_to_vegalite.md)
  /
  [`spec_from_vegalite()`](https://r-vellum.github.io/vellumplot/reference/spec_to_vegalite.md)
  no longer crash off the happy path.** Any unmapped mark, aesthetic,
  layer param, or scale transform (e.g.
  [`mark_smooth()`](https://r-vellum.github.io/vellumplot/reference/mark_histogram.md),
  a `group` encoding, `trans = "reverse"`) hit a lookup that threw
  `subscript out of bounds` instead of returning `NULL`, defeating the
  bridge’s own fallbacks. The translation now degrades as documented —
  the unsupported feature is dropped and reported in the warning —
  rather than aborting.

- **Constant text labels now render.** `mark_text(label = "...")` (a
  literal, not a mapped column) drew invisible `NA` glyphs; the label is
  now read from the layer params too. A text mark
  ([`mark_text()`](https://r-vellum.github.io/vellumplot/reference/mark_text.md)
  /
  [`mark_sf_label()`](https://r-vellum.github.io/vellumplot/reference/mark_sf_label.md)
  /
  [`mark_node_text()`](https://r-vellum.github.io/vellumplot/reference/mark_graph.md))
  with no `label` at all now errors clearly instead of drawing blanks.

- **[`mark_series_label()`](https://r-vellum.github.io/vellumplot/reference/mark_series_label.md)
  on a discrete x** now errors with a clear message (it labels each
  series at its largest x, which a categorical axis has no notion of)
  instead of a cryptic internal failure.

- **[`mark_sf_label()`](https://r-vellum.github.io/vellumplot/reference/mark_sf_label.md)
  skips empty-geometry features** (which have no interior point) rather
  than placing a label at `NA` coordinates.

- `guide_legend(override.aes =)` is now kept when a colour scale’s
  legend merges with its shape/size partner.

- **Colour-guide fixes** (all in the recently-added
  [`guide_colourbar()`](https://r-vellum.github.io/vellumplot/reference/guides.md)
  /
  [`guide_coloursteps()`](https://r-vellum.github.io/vellumplot/reference/guides.md)):
  `guide_coloursteps(reverse = TRUE)` no longer mislabels its segments
  (colours and boundary labels now flip together); a **horizontal**
  (`legend.position = "top"`/`"bottom"`) stepped bar or
  `guide_colourbar(barheight =)` no longer overflows its reserved row;
  `barwidth` now sets the bar length on a horizontal legend; a binned
  colour with `NA` shows its NA swatch under
  [`guide_coloursteps()`](https://r-vellum.github.io/vellumplot/reference/guides.md);
  and `label.position` is validated as `"right"`/`"left"` (the only
  positions a vertical bar supports).

- **An empty facet cell no longer crashes a mark with an
  [`after_stat()`](https://r-vellum.github.io/vellumplot/reference/after_stat.md)
  channel.** A
  [`facet_grid()`](https://r-vellum.github.io/vellumplot/reference/facet_wrap.md)
  layout with an unpopulated cell (or any empty stat input) drawing an
  aggregating mark
  ([`mark_bin2d()`](https://r-vellum.github.io/vellumplot/reference/mark_tile.md),
  [`mark_count()`](https://r-vellum.github.io/vellumplot/reference/mark_count.md),
  [`mark_hex()`](https://r-vellum.github.io/vellumplot/reference/mark_tile.md),
  [`mark_contour()`](https://r-vellum.github.io/vellumplot/reference/mark_contour.md),
  a `mark_histogram(y = after_stat(density))`, …) aborted the whole
  render with `object 'count' not found`; the empty layer now renders as
  a blank panel.

- **[`mcp_serve()`](https://r-vellum.github.io/vellumplot/reference/mcp_serve.md)
  now handles more than one request per process.** The stdin connection
  was left unopened, so each
  [`readLines()`](https://rdrr.io/r/base/readLines.html) reopened it and
  the loop saw end-of-file after the first line — a real MCP client died
  right after `initialize`. The connection is now opened once and held
  across the loop.

- **[`from_spec()`](https://r-vellum.github.io/vellumplot/reference/as_spec.md)
  /
  [`vplot_from_spec()`](https://r-vellum.github.io/vellumplot/reference/spec_diagnose.md)
  now honour supplied `data` for a spec with no data block**, instead of
  dropping it and failing later in compile with an opaque “argument must
  be coercible to non-negative integer”. A spec that maps fields but has
  (and is given) no data now errors clearly, naming the missing
  references.

- **[`transition_states()`](https://r-vellum.github.io/vellumplot/reference/transition_states.md)
  filters a layer’s own `data =` per keyframe.** A layer with its own
  data (e.g. a per-state annotation) was not subset to the current
  state, so every keyframe drew all states’ rows at once. A layer whose
  data lacks the state column still persists across all frames.

- **`labs(x = NULL)` now blanks the axis title** (ggplot2 parity),
  distinct from omitting the argument. Previously only `labs(x = "")`
  blanked it.

### New features

- `guide_legend(nested = TRUE)` draws a **size** legend as a
  proportional-symbol (“bubble”) legend: concentric, bottom-aligned
  circles with a leader from each to its label, instead of stacked rows.
  Best with a wide size range
  (`scale_size(range = c(2, 12)) |> ... guides(size = guide_legend(nested = TRUE))`).

- [`guide_coloursteps()`](https://r-vellum.github.io/vellumplot/reference/guides.md)
  (US alias
  [`guide_colorsteps()`](https://r-vellum.github.io/vellumplot/reference/guides.md))
  draws a **binned** colour scale as a segmented colour bar — the bin
  colours in order, labelled at the numeric boundaries — instead of the
  default discrete swatches. Takes the same `barwidth` / `barheight` /
  `ticks` / `label.position` tunables as
  [`guide_colourbar()`](https://r-vellum.github.io/vellumplot/reference/guides.md):
  `scale_color_binned() |> ... guides(color = guide_coloursteps())`.

- [`guide_colourbar()`](https://r-vellum.github.io/vellumplot/reference/guides.md)
  (and the US alias
  [`guide_colorbar()`](https://r-vellum.github.io/vellumplot/reference/guides.md))
  make the continuous colour bar tunable: `barwidth` / `barheight` (bar
  size in mm), `ticks` / `ticks.colour` (the break ticks), and
  `label.position` (`"right"` / `"left"` labels on a vertical bar), on
  top of the `title` / `reverse` that
  [`guide_legend()`](https://r-vellum.github.io/vellumplot/reference/guides.md)
  already offered for a colour bar. For example
  `guides(color = guide_colourbar(barheight = 60, ticks = FALSE))`.

- [`mark_sf_label()`](https://r-vellum.github.io/vellumplot/reference/mark_sf_label.md)
  labels each `sf` feature at its **interior point**
  ([`sf::st_point_on_surface()`](https://r-spatial.github.io/sf/reference/geos_unary.html),
  always inside the polygon), reprojected through the same
  [`coord_sf()`](https://r-vellum.github.io/vellumplot/reference/coord_sf.md)
  CRS as
  [`mark_sf()`](https://r-vellum.github.io/vellumplot/reference/mark_sf.md)
  so the labels land on the geometry. Repels crowded labels apart. Layer
  it over a
  [`mark_sf()`](https://r-vellum.github.io/vellumplot/reference/mark_sf.md)
  choropleth to name the regions:
  `vplot(nc) |> mark_sf(fill = AREA) |> mark_sf_label(label = NAME)`.

- [`guide_legend()`](https://r-vellum.github.io/vellumplot/reference/guides.md)
  gained an **`override.aes`** argument (ggplot2 parity): a named list
  of aesthetics forced on the legend **keys** only, independent of the
  plotted data —
  e.g. `guides(color = guide_legend(override.aes = list(size = 5, alpha = 1)))`
  draws large, opaque keys over a scatter of tiny translucent points.
  Recognised: `size`, `alpha`, `colour`/`color`, `fill`, `shape`,
  `linewidth`. The key cell grows to hold an overridden size.

- [`scale_x_continuous()`](https://r-vellum.github.io/vellumplot/reference/scale_x_continuous.md)
  /
  [`scale_y_continuous()`](https://r-vellum.github.io/vellumplot/reference/scale_x_continuous.md)
  gained an **`expand`** argument controlling axis padding: `NULL`
  (default) keeps the usual 5% margin, and a numeric `c(mult, add)` sets
  a proportion of the data range plus a constant in data units —
  e.g. `expand = c(0, 0)` clamps the axis exactly to the data.

- [`theme_sketch()`](https://r-vellum.github.io/vellumplot/reference/theme_sketch.md)
  now **sketch-ifies the plot’s current theme** instead of resetting to
  grey, so a self-contained chart that is deliberately axis-free
  ([`vwaffle()`](https://r-vellum.github.io/vellumplot/reference/vwaffle.md)
  /
  [`vvenn()`](https://r-vellum.github.io/vellumplot/reference/vvenn.md)
  /
  [`vsankey()`](https://r-vellum.github.io/vellumplot/reference/vsankey.md)
  / …) is no longer given back a grid and axes when hand-drawn. An
  ordinary axis chart is unchanged.

- **Tagged-PDF alt text no longer leaks internal identifiers.** A tagged
  PDF used to make every mark its own `Figure` whose `Alt` was the
  mark’s provenance id (`layer-1-line-g1`) — or, for a
  `mark_text(repel = TRUE)` label, its internal `vl_place` handle
  (`repel:panel-1-1:2:0`) — so a screen reader announced those strings,
  one per mark. Marks are now tagged as **artifacts**
  (`role = "presentation"`), leaving a single `Figure` that carries the
  [`plot_alt()`](https://r-vellum.github.io/vellumplot/reference/plot_alt.md)
  description. Provenance (`data-vellum-id`) and interactivity
  (`data-key`) are unchanged. Needs vellum ≥ 0.6.8 (which keeps the
  figure for an all-artifact described scene). Reported in
  [\#145](https://github.com/r-vellum/vellumplot/issues/145).

### New features

- [`mark_outlier_label()`](https://r-vellum.github.io/vellumplot/reference/mark_outlier_label.md)
  — label only the **outliers**, not every point. Keeps the rows whose
  `y` is an outlier (Tukey’s IQR rule by default, or `method = "sd"`,
  detected per colour/fill group) and labels just those, repelled apart.
  Map a `label` to name each; with none mapped, the outlier’s `y` value
  is the label.

- [`mark_series_label()`](https://r-vellum.github.io/vellumplot/reference/mark_series_label.md)
  — **direct labels**: name each colour series at its line end instead
  of in a legend (the direct-labels idiom). Maps the same
  `x`/`y`/`color` as the lines; the label text and colour come from the
  series, and the labels are pushed apart with the same repel solver as
  [`mark_text()`](https://r-vellum.github.io/vellumplot/reference/mark_text.md).
  Give the panel a little x-room
  ([`xlim()`](https://r-vellum.github.io/vellumplot/reference/lims.md))
  and drop the legend (`guides(color = "none")`).

- [`mark_signif()`](https://r-vellum.github.io/vellumplot/reference/mark_signif.md)
  — significance brackets (the ggsignif / ggpubr idiom): run a pairwise
  test (`wilcox.test` or `t.test`) between `x` groups and draw a bracket
  with its p-value (or stars) over each comparison. Brackets stack above
  the data and the y-axis expands to fit them. Add on top of a
  [`mark_boxplot()`](https://r-vellum.github.io/vellumplot/reference/mark_boxplot.md)
  /
  [`mark_violin()`](https://r-vellum.github.io/vellumplot/reference/mark_violin.md).

- [`scale_color_steps()`](https://r-vellum.github.io/vellumplot/reference/scale_fill_binned.md)
  /
  [`scale_fill_steps()`](https://r-vellum.github.io/vellumplot/reference/scale_fill_binned.md)
  — ggplot2-parity aliases of the binned colour scales (a continuous
  variable cut into steps).

- **Adaptive knit output.** When a plot is knitted (Quarto / R Markdown)
  to an HTML target it is now emitted as a crisp, selectable,
  resolution-independent inline **SVG**; other targets (LaTeX / Word)
  keep the default device render. One plot object, the best format per
  output — no conditional code.

- [`plot_data_uri()`](https://r-vellum.github.io/vellumplot/reference/plot_data_uri.md)
  encodes a plot as a self-contained `data:` URI (vector SVG by default,
  or `format = "png"`) — ready for an HTML `<img src>`, a Markdown
  image, an email, or a `gt` table’s non-HTML backends.

- Three more complete themes for ggplot2 parity:
  [`theme_light()`](https://r-vellum.github.io/vellumplot/reference/theme_gray.md),
  [`theme_dark()`](https://r-vellum.github.io/vellumplot/reference/theme_gray.md),
  and
  [`theme_linedraw()`](https://r-vellum.github.io/vellumplot/reference/theme_gray.md).

- Named palette scale constructors (thin wrappers over `palette =`,
  easing migration): `scale_*_viridis_c()`/`_d()` (the viridis maps —
  viridis/plasma/inferno/cividis/rocket/mako), `scale_*_brewer()`
  (discrete) and `scale_*_distiller()` (continuous) ColorBrewer-style
  palettes, and `scale_*_gradientn()` for an arbitrary n-stop colour
  ramp.

- [`scale_color_continuous()`](https://r-vellum.github.io/vellumplot/reference/scale_color_continuous.md)
  /
  [`scale_fill_continuous()`](https://r-vellum.github.io/vellumplot/reference/scale_color_continuous.md)
  gained a `limits =` argument (the direct form of `lims(color = ...)`).

- The named graph-layout registry gained `gem`, `graphopt`, `dh`, and
  `lgl` (igraph force-directed layouts, now reachable by name).

- [`vwaffle()`](https://r-vellum.github.io/vellumplot/reference/vwaffle.md)
  — a self-contained **waffle chart** (square pie): a grid of cells
  coloured by category, each category taking a share of the cells
  proportional to its count (largest-remainder allocation, so the cells
  sum exactly). Works from a `value` column or raw row counts.

- [`position_sina()`](https://r-vellum.github.io/vellumplot/reference/position.md)
  (and `position = "sina"`) spreads a category’s points along x by a
  quasirandom offset scaled to the local y-density, so the cloud traces
  the distribution’s shape (ggforce’s sina).

- [`mark_raincloud()`](https://r-vellum.github.io/vellumplot/reference/mark_raincloud.md)
  composes a **raincloud** — a one-sided density cloud
  ([`mark_halfeye()`](https://r-vellum.github.io/vellumplot/reference/mark_halfeye.md))
  with the raw observations as sina “rain” below it — in one call,
  forwarding any `color`/`fill` mapping to both layers.

- New reference and summary marks (ggplot2 parity):

  - [`mark_abline()`](https://r-vellum.github.io/vellumplot/reference/mark_abline.md)
    — a sloped reference line `y = slope * x + intercept` across the
    panel (`slope`/`intercept` may be vectors for several lines).
  - [`mark_function()`](https://r-vellum.github.io/vellumplot/reference/mark_abline.md)
    — a curve `y = fun(x)` sampled over the panel’s x range,
    e.g. `mark_function(fun = dnorm)` over a density histogram.
  - [`mark_pointrange()`](https://r-vellum.github.io/vellumplot/reference/mark_boxplot.md)
    /
    [`mark_crossbar()`](https://r-vellum.github.io/vellumplot/reference/mark_boxplot.md)
    — identity summary marks (a point or a box with `ymin`/`ymax`, the
    non-aggregating counterparts of
    [`mark_interval()`](https://r-vellum.github.io/vellumplot/reference/mark_halfeye.md)).
  - [`mark_count()`](https://r-vellum.github.io/vellumplot/reference/mark_count.md)
    — collapse coincident `(x, y)` points to one bubble sized by overlap
    count (`geom_count()` / `stat_sum()`); `size` defaults to
    `after_stat(n)`.

### Internal

- Performance and cleanup with no change to rendered output: the boxplot
  / violin / half-eye emitters group rows by category once instead of
  rescanning per level; the `sf` point path and the circle-pack /
  sunburst hierarchy layouts drop quadratic accumulation and repeated
  ancestor walks; the horizontal colour-bar computes each break position
  once.

### Bug fixes

- Interop round-trip fidelity: an integer stat parameter (e.g.
  `mark_histogram(bins = 20L)`) now survives
  [`as_spec()`](https://r-vellum.github.io/vellumplot/reference/as_spec.md)/[`from_spec()`](https://r-vellum.github.io/vellumplot/reference/as_spec.md)
  and JSON as an integer instead of silently widening to a double (which
  changed the spec hash). And a Vega-Lite export where two aesthetics
  map onto one channel (e.g. `color` and `fill`) now reports the dropped
  encoding rather than silently overwriting it.

- Clearer, earlier input validation across several surfaces:
  `scale_*_binned()` rejects a non-positive or non-scalar `n` and a
  non-scalar `style`; a numeric scale `range` rejects a non-finite
  bound; `coord_fixed(ratio=)`, `coord_polar(start=)`, and
  `coord_radial(start=/end=)` reject non-scalar or non-finite values;
  the pattern constructors reject a non-positive
  `spacing`/`size`/`linewidth`; `mark_rug(sides=)` and a rolling
  `window`’s `k` are validated; and an MCP `tools/call` with no tool
  name returns a clean error. Each previously failed late with an opaque
  message (or, for `set_mask(region=)`, silently ignored the argument —
  now rejected).

- A discrete position axis no longer draws spurious minor gridlines
  between and outside its categories.

- Legends with mixed titled and untitled guides no longer misalign: a
  guide with no title reserves no title band.

- An `NA` in a facet variable now consistently drops the row (matching
  ggplot2) rather than creating a spurious `"NA"` panel for
  character/multi-variable facets.

- Stacked bars/areas tolerate an `NA` height (dropped from the stack)
  instead of poisoning the whole group’s cumulative total.

- A non-finite scale break no longer anchors a stray gridline, tick, or
  axis label.

- Serializing a preset theme carrying an `element_*()` override now
  warns that the customisation is dropped (previously suppressed
  whenever a preset was set).

- [`clip_to()`](https://r-vellum.github.io/vellumplot/reference/clip.md)
  rejects a region vertex whose `group` is `NA` (it was silently
  dropped, deforming the clip).

- Several marks no longer silently ignore aesthetics they document:
  `alpha` now applies to
  [`mark_boxplot()`](https://r-vellum.github.io/vellumplot/reference/mark_boxplot.md),
  [`mark_errorbar()`](https://r-vellum.github.io/vellumplot/reference/mark_boxplot.md),
  [`mark_linerange()`](https://r-vellum.github.io/vellumplot/reference/mark_boxplot.md),
  [`mark_rule()`](https://r-vellum.github.io/vellumplot/reference/mark_point.md),
  [`mark_halfeye()`](https://r-vellum.github.io/vellumplot/reference/mark_halfeye.md)/[`mark_interval()`](https://r-vellum.github.io/vellumplot/reference/mark_halfeye.md),
  and the
  [`mark_smooth()`](https://r-vellum.github.io/vellumplot/reference/mark_histogram.md)
  band;
  [`mark_smooth()`](https://r-vellum.github.io/vellumplot/reference/mark_histogram.md)
  honours `linewidth` for its fitted line; and the text marks
  ([`mark_text()`](https://r-vellum.github.io/vellumplot/reference/mark_text.md),
  [`mark_label()`](https://r-vellum.github.io/vellumplot/reference/mark_text.md),
  [`mark_text_path()`](https://r-vellum.github.io/vellumplot/reference/mark_text_path.md))
  honour a mapped `size` (trained through a size scale, as points
  already were).

- [`facet_grid()`](https://r-vellum.github.io/vellumplot/reference/facet_wrap.md)
  no longer aborts when a row/column combination has no data: a
  structurally-empty panel (e.g. a histogram cell with no observations)
  now renders blank instead of killing the whole plot.

- One-sided continuous limits work as in ggplot2: `ylim(0, NA)` /
  `scale_*_continuous(limits = c(NA, hi))` now pin the supplied end and
  train the open end from the data, rather than silently collapsing the
  axis.

- Numeric variables drawn on a discrete axis
  (e.g. `mark_bar(x = a_number)`) order their categories numerically
  (`1, 2, 10`) instead of lexicographically (`1, 10, 2`).

- Overlaying two layers on one discrete axis, one mapping a `factor` and
  one a `character`, no longer drops or mislabels categories.

- A pie / donut
  ([`mark_pie()`](https://r-vellum.github.io/vellumplot/reference/mark_pie.md),
  [`mark_donut()`](https://r-vellum.github.io/vellumplot/reference/mark_pie.md))
  with a constant or short `x` no longer errors.

- [`mark_edge_bundle()`](https://r-vellum.github.io/vellumplot/reference/mark_graph.md)
  and
  [`mark_flow_map()`](https://r-vellum.github.io/vellumplot/reference/mark_graph.md)
  now accept their documented `effects =` argument (glow / shadow /
  outline) instead of rejecting every effect.

- `layout = "dendrogram"` reports a clear “needs a connected tree” error
  on a disconnected graph instead of an opaque internal failure.

- [`vtable()`](https://r-vellum.github.io/vellumplot/reference/vtable.md)
  renders a blank cell for a too-short or empty sparkline series instead
  of aborting the whole table.

- Non-looping
  [`transition_reveal()`](https://r-vellum.github.io/vellumplot/reference/transition_reveal.md)
  /
  [`transition_time()`](https://r-vellum.github.io/vellumplot/reference/transition_time.md)
  animations now reach their final keyframe instead of stopping roughly
  one frame short.

- Faceting on a column whose name is not a syntactic R name (e.g.
  `"Miles per Gallon"`, common after a Vega-Lite import) round-trips
  through
  [`as_spec()`](https://r-vellum.github.io/vellumplot/reference/as_spec.md)
  /
  [`from_spec()`](https://r-vellum.github.io/vellumplot/reference/as_spec.md)
  instead of crashing.

- **One variable colouring both nodes and edges now draws a single
  legend.** When a node/text colour and an edge colour resolve to the
  same scale — same title, levels, and palette, as in `vdendrogram(k =)`
  — the redundant edge guide folds into the node colour guide instead of
  drawing a second, identical legend beside it. Genuinely different node
  and edge colour scales still keep their own guides
  ([\#94](https://github.com/r-vellum/vellumplot/issues/94)).

- **Requires vellum \>= 0.6.8**, and
  [`plot_lint()`](https://r-vellum.github.io/vellumplot/reference/plot_lint.md)
  gained everything the linter gained there: 13 new rules, two of which
  vellumplot could not have had on its own — colours a colour-blind
  reader cannot tell apart, and characters no font on the running
  machine can draw. Every
  [`vellum::vl_lint()`](https://r-vellum.github.io/vellum/reference/vl_lint.html)
  argument now comes through — `exclude` to accept a finding you have
  already judged, `cvd` to pick which deficiency to check, `rules` to
  run one rule alone, and `min_text_pt` for a print-resolution
  legibility floor.

- **Breaking, minor:
  [`plot_lint()`](https://r-vellum.github.io/vellumplot/reference/plot_lint.md)’s
  thresholds must be named.** `...` now sits after `x`, so the optional
  arguments follow it — `plot_lint(p, 5)` used to mean `min_text_px = 5`
  and now fails, because the `5` reaches the engine as a rule name.
  Write `plot_lint(p, min_text_px = 5)`. This is the usual convention
  for arguments after `...`, and it is what makes `cvd =`/`exclude =`
  reach the engine.

- **Findings carry the box they refer to**, so
  [`vellum::vl_lint_overlay()`](https://r-vellum.github.io/vellum/reference/vl_lint_overlay.html)
  can draw the report onto the plot rather than describing it, and
  [`vellum::vl_lint_assert()`](https://r-vellum.github.io/vellum/reference/vl_lint_assert.html)
  can fail a test suite on it.
  [`plot_lint()`](https://r-vellum.github.io/vellumplot/reference/plot_lint.md)
  therefore returns four more columns (`x0`, `y0`, `x1`, `y1`); a
  grammar finding is about a scale rather than a node, so its box is
  `NA`.

- **The grammar rules are registered in the engine’s rule registry**
  instead of being stitched on afterwards.
  [`vellum::vl_lint_rules()`](https://r-vellum.github.io/vellum/reference/vl_lint_rule.html)
  lists `single_level_scale` and `legend_overflow` with a `grammar` tag,
  `rules =` selects them, and a plain
  [`vellum::vl_lint()`](https://r-vellum.github.io/vellum/reference/vl_lint.html)
  of a compiled plot now reports encoding problems alongside geometric
  ones —
  [`plot_lint()`](https://r-vellum.github.io/vellumplot/reference/plot_lint.md)
  is a thin wrapper rather than a second implementation.

  A registry rule is handed the resolved scene, which is not enough for
  a rule about the encoding, so a compiled scene carries a summary of
  its trained scales: the `kind` and `levels` of the legend-bearing
  ones, a couple of kilobytes, computed where the compile had already
  built them. Deliberately a summary and not the plot spec, which for
  50,000 rows runs past a megabyte and would keep the data alive for as
  long as anyone held the scene. It leaves the scene’s hash, serialised
  form and pixels untouched. A composition or table carries none — there
  is no one set of scales to report on — so those get the geometric
  findings only
  ([\#147](https://github.com/r-vellum/vellumplot/issues/147)).

- **Requires vellum \>= 0.6.7**, which fixes animated SVG output:
  duplicate `<defs>` ids across frames made every frame’s clip resolve
  to the first frame’s — hidden for all but one frame of the cycle, and
  a hidden `<clipPath>` child clips everything away — so
  `anim_save(".svg")` blinked once and then showed an empty panel. The
  same release also fixes frames playing in reverse.

- **[`mark_contour_filled()`](https://r-vellum.github.io/vellumplot/reference/mark_contour.md)
  closes bands that leave the grid.** A density band whose contour exits
  the estimation grid was closed with a straight chord back to its
  start, slicing triangular wedges across the panel (e.g.
  `mark_contour_filled(x = eruptions, y = waiting)` on `faithful`). Open
  contours are now closed along the grid boundary, so each band fills
  the correct region.

- **[`mark_scalebar()`](https://r-vellum.github.io/vellumplot/reference/map_decorations.md)
  labels read left-to-right in every corner.** With a right-anchored
  `position` (`"bottomright"` / `"topright"`) the `0` and distance
  labels were mirrored, putting the distance on the left. They now
  always read `0` at the left end and the distance at the right.

- **[`mark_sf()`](https://r-vellum.github.io/vellumplot/reference/mark_sf.md)
  no longer paints a constant `color` as the fill.** With both a
  constant `fill` and a constant `color`, the polygon fill took the
  stroke colour and the outline vanished. Fill and stroke are now
  resolved as the distinct channels they are: `fill` fills, `color`
  strokes.

## vellumplot 0.9.0

First tagged release. Everything below is included.

- **Merged choropleth regions.** `mark_sf(merge = TRUE)` dissolves
  adjacent features that share a fill into one region, so the internal
  borders between same-valued features disappear and each region is a
  single crisp path — no double-stroked seams, and exact in PDF. The
  union is real boolean geometry
  ([`vellum::vl_path_op()`](https://r-vellum.github.io/vellum/reference/vl_path_op.html)),
  holes and multipart features preserved. It is ignored on an
  interactive layer, where per-feature keys must survive.

- **Rotated and wrapping axis tick labels.** `axis.text.x` /
  `axis.text.y` now honour an `angle` —
  `theme(axis.text.x = element_text(angle = 45))` slants the labels and
  the gutter reserves the rotated height (an explicit `hjust`/`vjust`
  sets the anchor; otherwise the end of the run is pinned at the tick).
  When the labels are left horizontal, a long discrete label that would
  overrun its tick spacing wraps onto multiple lines instead of
  colliding with its neighbour, and the label row grows to fit — the
  per-tick companion of the title/subtitle/ caption wrapping already
  shipped. Labels that already fit are unchanged.

- **Multi-page PDFs and parallel batch export.**
  [`pdf_pages()`](https://r-vellum.github.io/vellumplot/reference/pdf_pages.md)
  writes several plots into one PDF (a report or slide deck), one plot
  per page — pages may differ in size and each keeps its accessibility
  tags — or splits a single faceted plot into one page per facet cell.
  [`render_all()`](https://r-vellum.github.io/vellumplot/reference/render_all.md)
  renders a list of plots to separate files across CPU cores (small
  multiples, batch export); it is byte-identical to rendering them one
  by one and parallelises via process forks on macOS/Linux (sequential
  on Windows). Both build on the engine’s
  [`vellum::pdf_pages()`](https://r-vellum.github.io/vellum/reference/pdf_pages.html)
  /
  [`vellum::render_all()`](https://r-vellum.github.io/vellum/reference/render_all.html).

- **Real blur effects;
  [`glow()`](https://r-vellum.github.io/vellumplot/reference/glow.md)/[`shadow()`](https://r-vellum.github.io/vellumplot/reference/shadow.md)
  now work on text.**
  [`glow()`](https://r-vellum.github.io/vellumplot/reference/glow.md)
  and
  [`shadow()`](https://r-vellum.github.io/vellumplot/reference/shadow.md)
  are drawn with the engine’s real Gaussian blur
  (`vellum::vl_viewport(blur=)`) — one softened, composited layer
  instead of a stack of N widened low-opacity copies. It is cheaper and
  smoother, and it lifts the old restriction that text could not glow:
  [`mark_text()`](https://r-vellum.github.io/vellumplot/reference/mark_text.md)
  /
  [`mark_label()`](https://r-vellum.github.io/vellumplot/reference/mark_text.md)
  now take an `effects =` argument and accept
  [`glow()`](https://r-vellum.github.io/vellumplot/reference/glow.md)
  and
  [`shadow()`](https://r-vellum.github.io/vellumplot/reference/shadow.md)
  (a *sharp*
  [`outline()`](https://r-vellum.github.io/vellumplot/reference/outline.md)
  still needs a glyph outline the text primitive can’t stroke).
  [`outline()`](https://r-vellum.github.io/vellumplot/reference/outline.md),
  [`motion()`](https://r-vellum.github.io/vellumplot/reference/motion.md),
  and
  [`echo()`](https://r-vellum.github.io/vellumplot/reference/motion.md)
  are unchanged. The
  [`glow()`](https://r-vellum.github.io/vellumplot/reference/glow.md)
  `layers` / `blend` arguments are kept for the neon look (opacity +
  composite) but no longer stack copies.

- **Relative text sizing and tabular figures.** `element_text(cex = )`
  sets a size multiplier that cascades through the theme (a base size
  scaled, rather than an absolute size at every call site). Axis tick
  labels are now set with tabular figures (`tnum`), so digit columns
  keep a constant width and stop jittering from tick to tick.

  Requires vellum \>= 0.6.4.

- **Venn / Euler diagrams:
  [`vvenn()`](https://r-vellum.github.io/vellumplot/reference/vvenn.md).**
  Draws 2 or 3 overlapping sets whose disjoint regions are rendered as
  **solid geometry** — computed with the engine’s boolean set operations
  ([`vellum::vl_path_op()`](https://r-vellum.github.io/vellum/reference/vl_path_op.html)),
  so overlapping regions do not alpha-composite and stay crisp,
  including in PDF where a rasterised mask degrades. Each region is
  filled by how many elements fall in exactly that combination of sets,
  and labelled with that count. Input is a named list of member vectors
  or a data frame of logical membership columns. Requires vellum \>=
  0.6.4.

- **SVG icon markers: `shape = <svg>`.** A point `shape` can now be an
  SVG icon — a path `d` string (what icon sets ship) or a path to a
  `.svg` file — drawn as a crisp vector marker via
  [`vellum::svg_grob()`](https://r-vellum.github.io/vellum/reference/vl_svg_path.html)
  instead of a built-in glyph. Pass a literal `d`/file for a constant
  icon, or map `shape` and give `scale_shape(values = )` one icon per
  level (the legend shows the icons); the `size` aesthetic scales them.
  The vector marker stays sharp at any zoom and in PDF, replacing the
  ggimage/ggsvg raster-per-point hacks. (Per-icon interactivity via
  `data_id` is not yet wired — the icons render on every backend.)
  Requires vellum \>= 0.6.4.

- **An accessibility pass.** Four pieces that make a plot legible for
  colour-blind and low-vision readers, and reproducible across machines:

  - `render_plot(cvd = )` renders a `.png` through a
    colour-vision-deficiency simulation (`"protanopia"`,
    `"deuteranopia"`, `"tritanopia"`, `"achromatopsia"`) so you can
    *see* a palette fail.
  - [`plot_lint()`](https://r-vellum.github.io/vellumplot/reference/plot_lint.md)
    flags the problems a green test suite hides: text below a legibility
    floor, colour contrast under the WCAG threshold, off-canvas or
    overlapping labels (geometric rules from the engine), plus
    grammar-level mistakes — a single-level encoding or a legend too
    long to read.
  - [`pattern_hatch()`](https://r-vellum.github.io/vellumplot/reference/pattern_hatch.md)
    adds a crisp **vector** hatch fill (via
    [`vellum::vl_hatch()`](https://r-vellum.github.io/vellum/reference/vl_hatch.html))
    that stays sharp in PDF and survives greyscale — a redundant,
    non-colour encoding, usable as a constant `fill` or a
    [`scale_pattern()`](https://r-vellum.github.io/vellumplot/reference/scale_pattern.md)
    value.
  - **Tagged PDF** now marks furniture (gridlines, ticks, panel/plot
    backgrounds) as decorative artifacts, so a screen reader skips them
    instead of reading every gridline; the figure-level alt text
    ([`plot_alt()`](https://r-vellum.github.io/vellumplot/reference/plot_alt.md))
    carries the meaning.
  - [`plot_manifest()`](https://r-vellum.github.io/vellumplot/reference/plot_manifest.md)
    fingerprints the resolved **fonts** and
    [`plot_verify()`](https://r-vellum.github.io/vellumplot/reference/plot_verify.md)
    reports a font mismatch as a **distinct outcome** (`fonts_ok`) from
    a data mismatch (`data_ok`) — a pixel difference from a missing font
    is a different cause, and fix, than a changed dataset.

  Requires vellum \>= 0.6.5.

- **[`mark_contour()`](https://r-vellum.github.io/vellumplot/reference/mark_contour.md)
  traces in the engine; `isoband` is no longer needed.** 2-D contour
  lines and filled contours are now traced by
  [`vellum::vl_contour()`](https://r-vellum.github.io/vellum/reference/vl_contour.html)
  (marching squares) instead of the `isoband` package, which is dropped
  from `Suggests`.
  [`mark_contour()`](https://r-vellum.github.io/vellumplot/reference/mark_contour.md)
  draws each contour as its own chained polyline (closed loops are
  closed), and
  [`mark_contour_filled()`](https://r-vellum.github.io/vellumplot/reference/mark_contour.md)
  paints the closed rings in level order for the layered filled-density
  look. A density field still uses
  [`MASS::kde2d()`](https://rdrr.io/pkg/MASS/man/kde2d.html); contouring
  a supplied `z` surface needs nothing extra. Requires vellum \>= 0.6.4.

- **Label repulsion works on every panel type.**
  `mark_text(repel = TRUE)` / `mark_label(repel = TRUE)` now go through
  the engine placement solver
  ([`vellum::vl_repel()`](https://r-vellum.github.io/vellum/reference/vl_place.html)),
  which solves in device pixels and applies the answer as an absolute
  millimetre offset. It is a single post-compile pass — no second
  compile — and it is coordinate-agnostic: **faceted, polar and warped
  (`coord_trans`) plots repel correctly**, where before they errored
  with “single cartesian panel only”. Labels in a faceted plot are
  solved per panel and kept inside it. The `seed` argument is now inert
  (the solver is deterministic) and is kept only for back-compatibility.
  Requires vellum \>= 0.6.4.

- **[`mark_text_path()`](https://r-vellum.github.io/vellumplot/reference/mark_text_path.md)
  — labels that follow a curve.** A new mark that sets one label per
  group along the group’s `x`/`y` path, each glyph rotated to the local
  tangent — for labelling a contour, an arc, or a trend line directly
  instead of with a legend. Split runs the usual way (a discrete `color`
  or a distinct `label` starts a new run); `hjust` slides the run along
  the path, `offset` lifts it off the baseline. Emits real, selectable
  `<text>` in SVG. Glyphs follow the tangent, so a path walked
  right-to-left sets its label upside-down — reverse the path to flip
  it. Requires vellum \>= 0.6.4.

- **Long plot titles, subtitles and captions wrap instead of
  overflowing.** A title / subtitle / caption longer than the page now
  wraps onto as many lines as it needs, and the layout reserves the
  height for them (previously the text ran straight off the right edge).
  Lines are aligned to the band’s `hjust` (left / centre / right), and
  short single-line labels are unchanged. Wrapping is to the page
  content width, measured in millimetres at compile time. Requires
  vellum \>= 0.6.4 (which fixes `grobheight()` to account for the
  wrapping when it sizes the band’s track).

- **Keys on more marks.** Now that the engine can key lines, polygons
  and text (vellum 0.6.x), the marks that could not previously be made
  interactive are:
  [`mark_line()`](https://r-vellum.github.io/vellumplot/reference/mark_point.md)
  /
  [`mark_step()`](https://r-vellum.github.io/vellumplot/reference/mark_area.md)
  (a series is one hoverable object; a colour mapping gives one keyed
  line per series),
  [`mark_area()`](https://r-vellum.github.io/vellumplot/reference/mark_area.md)
  /
  [`mark_ribbon()`](https://r-vellum.github.io/vellumplot/reference/mark_area.md)
  (the filled band as one polygon),
  [`mark_text()`](https://r-vellum.github.io/vellumplot/reference/mark_text.md)
  (each data label individually), and the sf polygon / choropleth marks
  (one keyed feature each). This release also fixes
  [`mark_label()`](https://r-vellum.github.io/vellumplot/reference/mark_text.md),
  whose rounded background box is now keyed as the label’s hit target —
  it was inert before — and
  [`mark_interval()`](https://r-vellum.github.io/vellumplot/reference/mark_halfeye.md)
  /
  [`mark_halfeye()`](https://r-vellum.github.io/vellumplot/reference/mark_halfeye.md),
  whose interval bars now carry the datum key like their slab and centre
  point already did. Set `data_id=` (and optionally `tooltip=`) on the
  mark to make it addressable; a mark left without a key stays out of
  `scene_model()`, so a plot’s furniture never becomes phantom
  interactive elements. Requires vellum \>= 0.6.3.

- **Portable plot specs.** A plot is now a serializable *document*:
  [`as_spec()`](https://r-vellum.github.io/vellumplot/reference/as_spec.md)
  turns a `PlotSpec` into a plain nested list and
  [`from_spec()`](https://r-vellum.github.io/vellumplot/reference/as_spec.md)
  rebuilds it, with
  [`spec_to_json()`](https://r-vellum.github.io/vellumplot/reference/spec_to_json.md)
  /
  [`spec_from_json()`](https://r-vellum.github.io/vellumplot/reference/spec_to_json.md)
  for the JSON wire format and
  [`spec_schema()`](https://r-vellum.github.io/vellumplot/reference/spec_schema.md)
  for the bundled JSON Schema. The serializer covers the encoding-level
  grammar exactly and **refuses** (with a classed
  `vellumplot_unserializable` error) anything a portable document cannot
  carry — custom transform functions, paint/pattern fills, sketch
  geometry, secondary axes — rather than dropping it silently.

- **LLM- / agent-native plotting.**
  [`spec_fields()`](https://r-vellum.github.io/vellumplot/reference/spec_fields.md)
  summarises a data frame’s columns and inferred encoding types to
  ground a model;
  [`vplot_from_spec()`](https://r-vellum.github.io/vellumplot/reference/spec_diagnose.md)
  /
  [`spec_diagnose()`](https://r-vellum.github.io/vellumplot/reference/spec_diagnose.md)
  validate a generated spec against the data and return *structured*
  diagnostics (unknown field with a suggestion, compile error) instead
  of a traceback; and
  [`mcp_serve()`](https://r-vellum.github.io/vellumplot/reference/mcp_serve.md)
  runs a pure-R Model Context Protocol server (bundled launcher at
  `system.file("mcp/server.R")`) exposing `get_schema` / `list_fields` /
  `render_spec` tools so an agent generates *validated data*, never
  executed code.
  [`vplot_ask()`](https://r-vellum.github.io/vellumplot/reference/vplot_ask.md)
  is a model-agnostic natural-language convenience over the three.

- **Vega-Lite interoperability.**
  [`spec_to_vegalite()`](https://r-vellum.github.io/vellumplot/reference/spec_to_vegalite.md)
  and
  [`spec_from_vegalite()`](https://r-vellum.github.io/vellumplot/reference/spec_to_vegalite.md)
  translate a plot to and from a Vega-Lite specification over a
  documented subset (marks, encodings, scales, `bin`/`count`, faceting,
  inline data, title), reporting any features they cannot map rather
  than diverging silently.

- **Click-to-source.**
  [`inspect_source()`](https://r-vellum.github.io/vellumplot/reference/inspect_source.md)
  declares (on the plot, not as a host flag) that a host should surface
  the source data rows behind a clicked or hovered element; it is
  carried in
  [`interaction_model()`](https://r-vellum.github.io/vellumplot/reference/interaction_model.md)
  and enacted by a host reading the scene’s provenance
  ([`provenance_payload()`](https://r-vellum.github.io/vellumplot/reference/provenance_payload.md)).

- **Self-documenting, reproducible plots.**
  [`provenance_join()`](https://r-vellum.github.io/vellumplot/reference/provenance_join.md)
  ties every drawn element to both its source data rows and its
  device-pixel geometry;
  [`provenance_payload()`](https://r-vellum.github.io/vellumplot/reference/provenance_payload.md)
  exposes the same as a click-to-source payload for a host; and
  [`plot_manifest()`](https://r-vellum.github.io/vellumplot/reference/plot_manifest.md) +
  `plot_svg(manifest = TRUE)` +
  [`plot_verify()`](https://r-vellum.github.io/vellumplot/reference/plot_verify.md)
  embed a data fingerprint in an SVG so a figure can be checked against
  the data it was drawn from.

- **Map decorations.** `coord_sf(graticule = TRUE)` draws meridians and
  parallels behind the map; because they are generated in
  longitude/latitude and reprojected, they curve correctly under a
  projected CRS (a straight grid would be wrong).
  [`mark_scalebar()`](https://r-vellum.github.io/vellumplot/reference/map_decorations.md)
  adds a segmented distance bar that sizes itself from the map’s CRS
  (units `"km"`/`"m"`/`"mi"`/`"ft"`), and
  [`mark_compass()`](https://r-vellum.github.io/vellumplot/reference/map_decorations.md)
  adds a north arrow; both are pinned to a panel corner via `position`.
  The scale bar and compass need no `sf` themselves, but do require a
  map coordinate system.

- **Keyframe animation.**
  [`transition_states()`](https://r-vellum.github.io/vellumplot/reference/transition_states.md)
  turns a plot into an animation over the levels of a column;
  [`animate()`](https://r-vellum.github.io/vellumplot/reference/animate.md)
  compiles one keyframe scene per state — training the scales **once
  over all states and freezing them**, so nothing retrains between
  frames (non-reactive keyframe animation) — and
  [`anim_save()`](https://r-vellum.github.io/vellumplot/reference/anim_save.md)
  tweens and encodes the in-between frames to a looping GIF, an animated
  PNG, or an **animated SVG** (`.svg` — resolution-independent, honours
  `prefers-reduced-motion`;
  [`anim_save()`](https://r-vellum.github.io/vellumplot/reference/anim_save.md)
  advises a raster format when a `.svg` scene is dense enough that one
  would be smaller) in one parallel, streaming pass in vellum’s Rust
  backend.
  [`ease_aes()`](https://r-vellum.github.io/vellumplot/reference/ease_aes.md)
  sets the easing (`linear`, or a family like
  `cubic`/`sine`/`elastic`/`bounce` with an `-in`/`-out`/`-in-out`
  direction). Position, size, alpha and colour interpolate (colour
  perceptually, in Oklab); discrete attributes snap.
  [`transition_time()`](https://r-vellum.github.io/vellumplot/reference/transition_time.md)
  is the continuous-time variant — it allocates frames in proportion to
  the time gaps, so unevenly spaced times play at a constant rate.
  Giving an animated mark a `data_id` enables per-element
  **enter/exit**: elements that appear fade in and elements that leave
  fade out (matched elements tween as usual); without it a stable
  element set is assumed.
  [`transition_reveal()`](https://r-vellum.github.io/vellumplot/reference/transition_reveal.md)
  wipes the plot into view left to right (the “line draws itself”
  animation) by growing a clip rectangle over a single compile. See the
  *Animation* article and `inst/examples/28-animation.R`. Requires the
  development version of vellum (`vl_render_animation()`).

## vellumplot 0.8.0

- **Flow maps:
  [`mark_flow_map()`](https://r-vellum.github.io/vellumplot/reference/mark_graph.md).**
  A one-to-many flow map on a
  [`vgraph()`](https://r-vellum.github.io/vellumplot/reference/vgraph.md)
  plot: a single `root` fans out to every destination along smooth,
  merging branches whose width tracks the flow volume (the Minard /
  migration-map idiom). `type = "spiral"` (default) builds an
  angle-restricted spiral tree from the package; `type = "steiner"`
  builds an approximate Steiner tree (additionally needs ). Edge
  `weight` drives the flow, which is mapped onto `width_range`. Needs
  the suggested package.

- **Edge bundling:
  [`mark_edge_bundle()`](https://r-vellum.github.io/vellumplot/reference/mark_graph.md).**
  A drop-in alternative to
  [`mark_edges()`](https://r-vellum.github.io/vellumplot/reference/mark_graph.md)
  that routes a graph’s edges as bundled curves instead of straight
  lines, so a dense node-link hairball collapses into a few legible
  trunks. `type` selects the algorithm (`"force"`, `"divided"`,
  `"stub"`, `"path"`, `"hammer"`, `"mingle"`) and `params` passes tuning
  through to the package, which computes the geometry; vellumplot draws
  the returned paths with the usual edge aesthetics (faint by default so
  overlapping trunks read as density). Needs the suggested package
  (`>= 1.0.0`).

- **Chord diagrams:
  [`vchord()`](https://r-vellum.github.io/vellumplot/reference/vchord.md).**
  Wraps a weighted flow (a `from`/`to`/`value` list or a square flow
  matrix) onto a circle – one arc per node, one ribbon per flow through
  the centre. Directed: each node’s arc splits into an outgoing then an
  incoming block, so `a -> b` and `b -> a` are distinct ribbons and
  self-flows loop within a node’s sector. `direction` shows a ribbon’s
  direction by fading it from source to target (`"gradient"`, default),
  stopping it short of the target (`"gap"`), or `"both"`. `sort`, `gap`,
  and `link_color` echo
  [`vsankey()`](https://r-vellum.github.io/vellumplot/reference/vsankey.md);
  [`mark_chord()`](https://r-vellum.github.io/vellumplot/reference/vchord.md)
  is the exported layer.

- **Removed the unused `max_overlaps` argument** from
  [`mark_text()`](https://r-vellum.github.io/vellumplot/reference/mark_text.md),
  [`mark_label()`](https://r-vellum.github.io/vellumplot/reference/mark_text.md),
  and
  [`mark_node_text()`](https://r-vellum.github.io/vellumplot/reference/mark_graph.md).
  It was reserved for a never-implemented overlap cap and did nothing;
  drop it from any call.

- **More robust handling of degenerate and extreme inputs.** A single
  distinct value on an axis under
  [`coord_fixed()`](https://r-vellum.github.io/vellumplot/reference/coord_cartesian.md)
  /
  [`coord_sf()`](https://r-vellum.github.io/vellumplot/reference/coord_sf.md)
  no longer collapses the panel to nothing; a map centred on a pole no
  longer gets a runaway aspect ratio; a circle-pack of collinear
  equal-value leaves no longer produces `NaN` coordinates; and a
  pathologically deep hierarchy or dendrogram aborts with a clear “too
  deep” message instead of overflowing the call stack.

- **`mark_line(window = )` requires a positive integer `k`.** A zero,
  negative, or fractional window size now errors clearly instead of
  silently producing a wrong (or empty) result.

- **A computed-constant `if_false` in
  [`condition()`](https://r-vellum.github.io/vellumplot/reference/condition.md)
  is carried into the interaction model.** A negative literal
  (e.g. `-0.5`) or a computed constant (e.g. `grey(0.5)`) was previously
  dropped; only genuine per-row column references are now excluded (and
  carried per element instead).

- **A faceted layer whose own data lacks the facet variable still draws
  on every panel**, but a genuine evaluation error there is no longer
  silently swallowed into that fallback.

- **`mark_point(auto = TRUE)` no longer datashades under a warped
  coordinate system.** Under
  [`coord_polar()`](https://r-vellum.github.io/vellumplot/reference/coord_polar.md)
  /
  [`coord_trans()`](https://r-vellum.github.io/vellumplot/reference/coord_trans.md)
  the \>50000-row datashade fallback — which bins in linear data space —
  would rasterise into the wrong place; it is now skipped and the vector
  path draws, matching the documented behaviour and the other `auto`
  marks (line/step/segment/edges).

- **A sankey column with too many nodes errors clearly.** When a column
  has more nodes than its inter-node gaps can fit, the node/ribbon
  heights previously went negative and spilled outside the panel;
  [`vsankey()`](https://r-vellum.github.io/vellumplot/reference/vsankey.md)
  /
  [`mark_sankey()`](https://r-vellum.github.io/vellumplot/reference/vsankey.md)
  now abort with a message pointing at `node_gap`.

- **Aggregating stats drop missing summaries consistently, with a
  warning.** For a value-summarising bar (`mark_bar(y = , fun = )` and
  friends), a category whose summary is `NA` (an empty group, or a
  summary of data containing `NA` when the function does not remove it)
  is now dropped with a warning on **both** the grouped and ungrouped
  paths, which previously treated `NA` differently. A layer mapping both
  `color` and `fill` also keeps both aligned after aggregation (`fill`
  could previously be left at the wrong length).

- **Clearer errors for malformed scale bounds.**
  [`scale_x_continuous()`](https://r-vellum.github.io/vellumplot/reference/scale_x_continuous.md),
  [`scale_y_continuous()`](https://r-vellum.github.io/vellumplot/reference/scale_x_continuous.md),
  [`scale_size()`](https://r-vellum.github.io/vellumplot/reference/scale_size.md),
  [`scale_size_area()`](https://r-vellum.github.io/vellumplot/reference/scale_size.md),
  [`scale_alpha()`](https://r-vellum.github.io/vellumplot/reference/scale_alpha.md),
  [`scale_edge_width()`](https://r-vellum.github.io/vellumplot/reference/scale_edge_width.md),
  and
  [`scale_edge_alpha()`](https://r-vellum.github.io/vellumplot/reference/scale_edge.md)
  now reject a `limits` (or output `range`) that is not a length-2
  vector — and, for the size/alpha/edge scales, a non-numeric one — with
  a clear message, instead of failing later with a cryptic low-level
  error (e.g. `'length = 2' in coercion to 'logical(1)'`).
  [`scale_size_area()`](https://r-vellum.github.io/vellumplot/reference/scale_size.md)
  also validates `max_size`.

- **[`add_marginal()`](https://r-vellum.github.io/vellumplot/reference/add_marginal.md)
  rejects a non-numeric mapping.** A factor `x`/`y` previously slipped
  through and the marginal was computed over the integer level codes
  rather than the data; it now errors clearly, as a character column
  already did.

- **Stricter validation of interactivity and layout arguments.**
  [`select_point()`](https://r-vellum.github.io/vellumplot/reference/select_point.md)/[`select_interval()`](https://r-vellum.github.io/vellumplot/reference/select_interval.md)
  reject a non-logical `toggle`/`empty` (it was silently coerced to
  `FALSE`);
  [`vgraph()`](https://r-vellum.github.io/vellumplot/reference/vgraph.md)
  validates `width`/`height` like
  [`vsankey()`](https://r-vellum.github.io/vellumplot/reference/vsankey.md)/[`vhierarchy()`](https://r-vellum.github.io/vellumplot/reference/vhierarchy.md);
  and
  [`area()`](https://r-vellum.github.io/vellumplot/reference/area.md)
  rejects a non-numeric or non-integer cell index instead of aborting
  with an opaque “missing value where TRUE/FALSE needed”.

- **[`mark_text()`](https://r-vellum.github.io/vellumplot/reference/mark_text.md)
  honours `hjust`/`vjust` passed as a variable.** They were only read as
  constant params, so a value routed through a variable (as
  [`vdendrogram()`](https://r-vellum.github.io/vellumplot/reference/vdendrogram.md)
  does per direction) silently fell back to centred, letting leaf labels
  run over the edges. `.emit_text()` now reads them value-first, like
  `angle`.
  [`vdendrogram()`](https://r-vellum.github.io/vellumplot/reference/vdendrogram.md)
  leaf labels also get a larger default gap.

- **Dendrograms and unrooted trees.**
  [`vgraph()`](https://r-vellum.github.io/vellumplot/reference/vgraph.md)
  now accepts a base `hclust`/`dendrogram` and gains a height-aware
  `"dendrogram"` layout plus an `"unrooted"` layout (via
  [`graphlayouts::layout_as_tree_unrooted()`](https://schochastics.github.io/graphlayouts/reference/layout_tree_unrooted.html),
  needs graphlayouts \>= 1.2.5). `mark_edges(routing = "elbow")` gained
  `elbow_at` / `elbow_axis` so the elbow can be the dendrogram *bracket*
  (corner at the parent’s level) rather than only the midpoint S-bend.
  [`vdendrogram()`](https://r-vellum.github.io/vellumplot/reference/vdendrogram.md)
  is a one-line preset: bracket edges, leaf labels, `direction`, and `k`
  to cut the tree and colour clusters. Also fixes
  `mark_node_text(label = )` so an explicit `label` mapping overrides
  the default vertex name (it was previously ignored).

- **[`vhierarchy()`](https://r-vellum.github.io/vellumplot/reference/vhierarchy.md)
  respects `scale_fill_*()`.** By default nodes are still coloured by
  their depth-1 branch and lightened with depth, but the branch is now
  an ordinary discrete fill scale, so
  [`scale_fill_manual()`](https://r-vellum.github.io/vellumplot/reference/scale_color_continuous.md)
  /
  [`scale_fill_discrete()`](https://r-vellum.github.io/vellumplot/reference/scale_color_continuous.md)
  recolour the branches and a `lighten` argument controls the depth fade
  (`0` = flat colour per branch). Mapping `fill` to a node column
  instead colours every node by that variable (discrete or continuous,
  with the matching `scale_fill_*()`), with no depth fade.

## vellumplot 0.7.0

- **New
  [`vhierarchy()`](https://r-vellum.github.io/vellumplot/reference/vhierarchy.md)
  for space-filling hierarchies — breaking.**
  `vhierarchy(id, parent, value, type = )` draws a tree four ways from
  one parent list, switching only `type`: `"sunburst"` (default),
  `"icicle"`, `"treemap"`, or `"circlepack"`. This **replaces
  `vsunburst()`** — `vhierarchy(..., type = "sunburst")` reproduces the
  old radial sunburst, and `vsunburst()` / `mark_sunburst()` are
  removed. Treemaps use a squarified layout; circle-pack is a faithful
  port of d3’s front-chain packing.
  [`mark_hierarchy()`](https://r-vellum.github.io/vellumplot/reference/vhierarchy.md)
  is the exported layer.

- **Sunbursts, polar pies, and self-loops render un-mirrored.** Requires
  vellum (\>= 0.5.1), which fixes `sector_grob()`/`loop_grob()` to draw
  in the same y-up frame as every other primitive. Sunburst segment
  labels now sit on their own wedges (they previously landed on the
  vertical mirror on unbalanced trees), sunbursts wind clockwise from
  twelve o’clock as documented, and graph self-loops point into the
  empty gap between a vertex’s incident edges rather than its mirror
  image.

- **`select_point(group_by=)` now links whole groups.** A point
  selection with `group_by` / `fields` groups elements sharing those
  column values, so hovering or clicking one mark highlights (and
  [`condition()`](https://r-vellum.github.io/vellumplot/reference/condition.md)
  spotlights) its whole group — the “hover a series, light up the
  series” behaviour. Implemented by emitting the group as the element
  `hover_group`, so it needs no widget change; a user-declared
  `hover_group` still wins. Inert on a static render.

- **Declarative interactivity (new).** Interaction is now part of the
  plot spec rather than something a host is configured to do. Declare a
  named selection with
  [`select_point()`](https://r-vellum.github.io/vellumplot/reference/select_point.md)
  (click/hover) or
  [`select_interval()`](https://r-vellum.github.io/vellumplot/reference/select_interval.md)
  (brush/lasso), then refer to it from
  [`condition()`](https://r-vellum.github.io/vellumplot/reference/condition.md)
  (style an aesthetic by selection membership),
  [`filter_by()`](https://r-vellum.github.io/vellumplot/reference/filter_by.md)
  (show only members — point a second view at the same selection for
  cross-filtering), or
  [`bind_scale()`](https://r-vellum.github.io/vellumplot/reference/bind_scale.md)
  (drive another panel’s view, for overview + detail).
  [`add_selection()`](https://r-vellum.github.io/vellumplot/reference/add_selection.md)
  shares a free-standing selection across views;
  [`interaction_model()`](https://r-vellum.github.io/vellumplot/reference/interaction_model.md)
  returns the compiled declaration block a host reads. Every node is
  inert on a static render (a plot with interactions renders
  byte-for-byte identically to one without), and
  `condition("s", g, "grey80")` trains scales and draws exactly like
  `color = g`. Enacted by `vellumwidget`.

## vellumplot 0.6.0

- **Sankey styling options.**
  [`vsankey()`](https://r-vellum.github.io/vellumplot/reference/vsankey.md)
  /
  [`mark_sankey()`](https://r-vellum.github.io/vellumplot/reference/vsankey.md)
  gain `show_values` (append each node’s value to its label),
  `flow_color` (`"source"`, `"target"`, or `"gradient"` — a
  source-to-target colour fade per ribbon), and `node_width` /
  `node_gap` to tune the node rectangles.

- **Sankey crossing minimisation.**
  [`vsankey()`](https://r-vellum.github.io/vellumplot/reference/vsankey.md)
  now orders the nodes within each column with the Sugiyama barycenter
  heuristic to minimise ribbon crossings (previously first-appearance
  order, which left many avoidable crossings). The reordering is
  deterministic and pure R. A related fix stacks each node’s ribbon
  slices to meet the node in the same vertical order as the nodes they
  connect to, removing the remaining crossings within a fan of ribbons.

- **Sunburst rendering fixes.** `vsunburst()` now colours wedges by
  their top-level branch (each branch a distinct hue, lightened with
  depth) instead of a single colour per ring — sibling branches were
  previously indistinguishable. It also starts the first wedge at twelve
  o’clock and winds clockwise, matching the package’s pies/roses
  (`coord_polar`) rather than starting at three o’clock
  counter-clockwise.

- **Sunburst / radial hierarchies: `vsunburst()`.** A new plot type for
  part-of-whole hierarchies, from a *parent list* — `id`, `parent` (`NA`
  at the root), and `value` (leaf values; internal nodes sum their
  children). Depth maps to a ring and each node’s angular span is its
  share of its parent’s, drawn as one batched `sector_grob` in an
  aspect-locked, axis-free square panel (mirroring
  [`vsankey()`](https://r-vellum.github.io/vellumplot/reference/vsankey.md)/[`vgraph()`](https://r-vellum.github.io/vellumplot/reference/vgraph.md)).
  `inner_radius` opens a central hole (a donut/ring sunburst); nodes are
  coloured by depth. `mark_sunburst()` is the exported layer. See
  `vignette("flows-and-hierarchies")`.

- **Sankey / flow diagrams:
  [`vsankey()`](https://r-vellum.github.io/vellumplot/reference/vsankey.md).**
  A new plot type for layered flows, built from a *flow list* — one row
  per flow with `from`, `to`, and `value` (the ribbon width). Nodes are
  the union of `from`/`to`; a node that is both a source and a target
  makes the diagram multi-stage. `vsankey(data, from, to, value)`
  returns a ready, axis-free plot (mirroring
  [`vgraph()`](https://r-vellum.github.io/vellumplot/reference/vgraph.md));
  [`mark_sankey()`](https://r-vellum.github.io/vellumplot/reference/vsankey.md)
  is the exported layer it adds. The layout is computed R-side
  (longest-path layering, value-proportional node heights and ribbon
  widths, filled Bézier ribbons) and is deterministic. Flows must form a
  DAG; nodes are coloured from the qualitative palette. See
  `vignette("flows-and-hierarchies")`.

- **Uncertainty marks:
  [`mark_halfeye()`](https://r-vellum.github.io/vellumplot/reference/mark_halfeye.md)
  and
  [`mark_interval()`](https://r-vellum.github.io/vellumplot/reference/mark_halfeye.md).**
  ggdist-style slab + interval marks for sample/posterior input (many
  `y` rows per categorical `x`).
  [`mark_halfeye()`](https://r-vellum.github.io/vellumplot/reference/mark_halfeye.md)
  draws a one-sided density slab with a point-interval at its base — the
  median (or `point = "mean"`), a thick inner and thin outer
  equal-tailed quantile interval at the `.width` probabilities (default
  `c(0.66, 0.95)`);
  [`mark_interval()`](https://r-vellum.github.io/vellumplot/reference/mark_halfeye.md)
  is the point-interval alone. A natural fit for visualising posterior
  draws (e.g. from ).

- **[`coord_radial()`](https://r-vellum.github.io/vellumplot/reference/coord_polar.md)
  and
  [`scale_size_area()`](https://r-vellum.github.io/vellumplot/reference/scale_size.md).**
  [`coord_radial()`](https://r-vellum.github.io/vellumplot/reference/coord_polar.md)
  is a fuller polar system (ggplot2 3.5’s name): besides
  `theta`/`start`/`direction` it takes `end` to sweep only a **partial
  arc** (e.g. `start = -pi/2, end = pi/2` for a semicircular gauge) and
  `inner_radius` for a **donut hole**; with the defaults it matches
  [`coord_polar()`](https://r-vellum.github.io/vellumplot/reference/coord_polar.md).
  [`scale_size_area()`](https://r-vellum.github.io/vellumplot/reference/scale_size.md)
  maps a value to the marker’s **area** (value `0` → size `0`), the
  perceptually honest default for bubble charts, with `max_size` the
  size of the largest value.

- **Sankey labels stay on-panel.**
  [`vsankey()`](https://r-vellum.github.io/vellumplot/reference/vsankey.md)
  now reserves horizontal margin for node labels, so the source column’s
  labels (drawn to their left) and the terminal column’s (drawn to their
  right) no longer clip at the panel edge.

- **Robustness of the new marks.** `vsunburst()`/`mark_sunburst()` now
  reject a missing or negative leaf `value` with a clear message
  (instead of a cryptic downstream error), and `mark_sunburst()`
  validates `inner_radius` like `vsunburst()` and
  [`coord_radial()`](https://r-vellum.github.io/vellumplot/reference/coord_polar.md)
  do.
  [`mark_halfeye()`](https://r-vellum.github.io/vellumplot/reference/mark_halfeye.md)/[`mark_interval()`](https://r-vellum.github.io/vellumplot/reference/mark_halfeye.md)
  skip a category with fewer than two finite observations (with a
  warning) rather than drawing an empty interval, and reject a `width =`
  argument (a likely typo for `.width`) that was previously ignored
  silently.

- **Consistent argument names for the hole radius / ridge height.** The
  central-hole fraction is now spelled `inner_radius` everywhere it
  appears:
  [`coord_radial()`](https://r-vellum.github.io/vellumplot/reference/coord_polar.md),
  `vsunburst()`/`mark_sunburst()`, and
  [`mark_donut()`](https://r-vellum.github.io/vellumplot/reference/mark_pie.md)
  (was `hole`).
  [`mark_ridgeline()`](https://r-vellum.github.io/vellumplot/reference/mark_violin.md)’s
  overlap control is now `height` (was `scale`, which collided with
  `mark_halfeye(scale=)`, a different quantity).

- **Consistent `sketch` / `blend` passthrough.**
  [`mark_ecdf()`](https://r-vellum.github.io/vellumplot/reference/mark_ecdf.md),
  [`mark_contour()`](https://r-vellum.github.io/vellumplot/reference/mark_contour.md),
  [`mark_contour_filled()`](https://r-vellum.github.io/vellumplot/reference/mark_contour.md),
  [`mark_dotplot()`](https://r-vellum.github.io/vellumplot/reference/mark_violin.md),
  [`mark_qq()`](https://r-vellum.github.io/vellumplot/reference/mark_ecdf.md),
  and
  [`mark_qq_line()`](https://r-vellum.github.io/vellumplot/reference/mark_ecdf.md)
  now accept a per-layer `sketch =` (their emitters already honoured
  it), and
  [`mark_pie()`](https://r-vellum.github.io/vellumplot/reference/mark_pie.md)
  /
  [`mark_donut()`](https://r-vellum.github.io/vellumplot/reference/mark_pie.md)
  accept `blend =`, matching the rest of the mark surface.

- **Parameterised position adjustments.** New
  [`position_nudge()`](https://r-vellum.github.io/vellumplot/reference/position.md),
  [`position_jitter()`](https://r-vellum.github.io/vellumplot/reference/position.md),
  [`position_dodge()`](https://r-vellum.github.io/vellumplot/reference/position.md),
  [`position_dodge2()`](https://r-vellum.github.io/vellumplot/reference/position.md),
  and
  [`position_jitterdodge()`](https://r-vellum.github.io/vellumplot/reference/position.md)
  give a mark’s `position` tunable parameters (a bare string like
  `"dodge"` still works with the defaults). Adds three adjustments:
  `nudge` (shift every element by a constant in data units), `dodge2`
  (dodge by the groups actually present at each x, filling the band with
  a `padding` gap — so ragged groupings stay centred), and `jitterdodge`
  (jitter points within their dodged slot).
  `position_jitter(width=, height=, seed=)` and `position_dodge(width=)`
  expose the previously-fixed jitter/dodge extents. A plot using the old
  string positions is unchanged.

- **Label repulsion: `mark_text(repel = TRUE)` /
  `mark_label(repel = TRUE)`.** Overlapping text labels are moved apart
  with a force-directed layout (ggrepel-style), each keeping a thin
  leader line back to its point. Because the plot size is fixed on the
  spec, the repulsion is resolved *exactly* against the true rendered
  panel — a two-pass compile that reads the panel’s device geometry from
  [`vellum::scene_model()`](https://r-vellum.github.io/vellum/reference/scene_model.html),
  relaxes the label boxes in pixel space, and maps the result back — so
  it needs no approximation and no `vellum` change, and is deterministic
  under `seed`. Tunable via `box_padding`, `point_padding`,
  `min_segment_length`, and `seed`. Limited to a single cartesian panel
  for now (facets / composition / polar error clearly).

- **`mark_line(window = )`: rolling / cumulative / offset transforms.**
  A line can now transform its `y` per group (over rows ordered by `x`)
  before drawing — moving `mean`/`sum`/`median`/`min`/`max` over a
  window of `k`, running `cumsum`/`cummean`/`cummax`/`cummin`,
  `lag`/`lead` shifts, or `rank`. Pass an op name (`window = "mean"`) or
  a list
  (`window = list(op = "mean", k = 7, align = "right", partial = TRUE)`);
  `align` is trailing/leading/centred and `partial` fills the edges from
  the shorter window so the line stays continuous. A plot without
  `window` is unchanged.

- **Diverging colour scales:
  [`scale_color_gradient2()`](https://r-vellum.github.io/vellumplot/reference/scale_color_continuous.md)
  /
  [`scale_fill_gradient2()`](https://r-vellum.github.io/vellumplot/reference/scale_color_continuous.md).**
  A three-point ramp (`low`–`mid`–`high`) centred on `midpoint` (default
  `0`), rescaled *about the midpoint*
  ([`scales::rescale_mid`](https://scales.r-lib.org/reference/rescale_mid.html))
  so the neutral colour sits on the chosen value and each side spans as
  far as the data reaches — the correct scale for signed / anomaly data.
  A diverging continuous colorbar also reports `midpoint` + `diverging`
  in its `colorbar` descriptor, so an interactive host can centre a
  value-range filter on the neutral value.

- **`symlog` position transform.**
  `scale_x_continuous(trans = "symlog")` (and `y`) adds a symmetric-log
  axis: linear through zero, logarithmic in the tails
  (`sign(x) · log10(1 + |x|)`), so signed data spanning several orders
  of magnitude — including zero and negatives, which `log10` cannot show
  — reads on one axis. Breaks sit at zero and signed powers of ten. The
  transform name flows into the panel `scales` descriptor like the other
  transforms.

- **New group-region marks:
  [`mark_ellipse()`](https://r-vellum.github.io/vellumplot/reference/mark_ellipse.md)
  and
  [`mark_hull()`](https://r-vellum.github.io/vellumplot/reference/mark_ellipse.md).**
  Both enclose a set of `(x, y)` points in a single region drawn over a
  scatter — one region per group when a `color`/`fill` is mapped.
  [`mark_ellipse()`](https://r-vellum.github.io/vellumplot/reference/mark_ellipse.md)
  draws a covariance ellipse (`type = "t"` robust default via , or
  `"norm"`/`"euclid"`), following ggplot2’s `stat_ellipse()`;
  [`mark_hull()`](https://r-vellum.github.io/vellumplot/reference/mark_ellipse.md)
  draws the convex hull. Both are unfilled boundaries by default
  (map/set a `fill` to shade them) and need at least 3 points per group.
  The region’s boundary trains the position scales, so an ellipse that
  bulges past the data is not clipped.

- **[`mark_smooth()`](https://r-vellum.github.io/vellumplot/reference/mark_histogram.md)
  gains real smoothing methods.** Beyond `"lm"`, the smooth mark now
  fits `"loess"` (local regression, `span =`), `"glm"` (with a `family`
  via `method.args`, e.g. logistic — the fit and its ribbon are
  back-transformed from the link scale), `"gam"` (a penalised smooth,
  default `y ~ s(x)`; needs ), and `"rq"` (quantile regression at a
  single `method.args$tau`; needs , line only, no ribbon). The default
  `method = "auto"` picks `loess` for small groups (\< 1000 points) and
  `gam` for large ones, as in ggplot2. New `formula`, `span`, and
  `method.args` arguments; `glm`/`gam` bands use a normal interval,
  `lm`/`loess` a t-interval. Previously
  [`mark_smooth()`](https://r-vellum.github.io/vellumplot/reference/mark_histogram.md)
  errored on any method other than `"lm"`. and are Suggests — a gated
  method errors clearly if its package is absent.

- **Data panels are emitted as pannable, gridlines tagged.** Cartesian
  data panels (including `coord_flip` and a linear `coord_trans`) now
  push a `pannable` vellum viewport, and gridlines carry
  `role = "grid"`. This is inert for static rendering but lets an
  interactive host (`vellumwidget`) pan/zoom a panel’s marks while its
  clip + axes stay fixed and hide/redraw gridlines — the groundwork for
  axis-aware zoom. Polar / nonlinear-`coord_trans` panels stay
  non-pannable. Requires the current development `vellum`.

- **Continuous colorbar filter metadata.** A continuous `color` scale
  now attaches each mark’s colour value as `filter_value` in its element
  `meta`, and a `colorbar` descriptor (value domain + orientation) to
  the gradient-bar grob. Together (via
  [`vellum::scene_model()`](https://r-vellum.github.io/vellum/reference/scene_model.html))
  these let a host such as `vellumwidget` overlay an interactive
  value-range filter on the colorbar. Discrete/binned colour scales are
  unaffected. No change to rendered output.

- **Panels now carry a `scales` descriptor for interactive hosts.** Each
  cartesian data panel’s viewport gains a `meta$scales` record — per
  axis: `type` (continuous / log10 / discrete / binned / date /
  datetime), `transform`, the data and native domains, tick breaks +
  labels, and `time_unit` for date/datetime axes. It surfaces via
  `vellum::scene_model()$panels$meta` and lets a host (e.g.
  `vellumwidget`) map device pixels back to data values — so a brush or
  a reported view can be expressed in data coordinates, not just pixels.
  Requires `vellum` (\>= 0.4.0.9000). Internal: trained position scales
  now also record their `transform` name and, for date/time axes, a
  `time_unit` (previously the date/datetime nature was lost after
  training). No change to rendered output.

## vellumplot 0.5.0

- **Rich [`md()`](https://r-vellum.github.io/vellumplot/reference/md.md)
  legend titles no longer clip.** A legend built from a rich title
  (`scale_color_continuous(name = md("Power (hp m^2^)"))`,
  `labs(color = md(...))`) measured the title as zero width, so the
  legend reserved no room for it and the drawn title spilled off the
  page. Titles are now measured through vellum’s rich text path
  (`vl_strwidth()`), reserving the space they actually occupy.

- **Secondary axes.** Continuous position scales gain a `sec.axis`
  argument fed by the new
  [`sec_axis()`](https://r-vellum.github.io/vellumplot/reference/sec_axis.md)
  /
  [`dup_axis()`](https://r-vellum.github.io/vellumplot/reference/sec_axis.md):
  a second set of ticks and labels on the opposite edge (top for `x`,
  right for `y`), computed as a 1:1 monotonic transform of the primary
  axis — e.g.
  `scale_x_continuous(sec.axis = sec_axis(~ . * 1.8 + 32, name = "°F"))`
  for a unit conversion, or
  [`dup_axis()`](https://r-vellum.github.io/vellumplot/reference/sec_axis.md)
  to duplicate an axis on a wide plot. The transform is a formula,
  function, or `scales::transform_*()` object. Scoped to the default
  Cartesian system with shared facet scales; combining it with
  [`coord_flip()`](https://r-vellum.github.io/vellumplot/reference/coord_cartesian.md)
  /
  [`coord_polar()`](https://r-vellum.github.io/vellumplot/reference/coord_polar.md)
  /
  [`coord_trans()`](https://r-vellum.github.io/vellumplot/reference/coord_trans.md),
  free facet scales, or
  [`add_marginal()`](https://r-vellum.github.io/vellumplot/reference/add_marginal.md)
  raises a clear error, and it is not drawn inside a plot composition. A
  plot without a `sec.axis` is byte-for-byte unchanged.

- **Datashading now covers dense lines and large-graph edges.**
  [`mark_line()`](https://r-vellum.github.io/vellumplot/reference/mark_point.md),
  [`mark_step()`](https://r-vellum.github.io/vellumplot/reference/mark_area.md),
  [`mark_segment()`](https://r-vellum.github.io/vellumplot/reference/mark_segment.md),
  and
  [`mark_edges()`](https://r-vellum.github.io/vellumplot/reference/mark_graph.md)
  gain an `auto = TRUE` switch (parallel to `mark_point(auto = TRUE)`):
  past a row threshold the layer rasterises into a line- /
  segment-density field via
  [`vellum::datashade_lines()`](https://r-vellum.github.io/vellum/reference/datashade_lines.html)
  /
  [`vellum::datashade_segments()`](https://r-vellum.github.io/vellum/reference/datashade_lines.html)
  instead of emitting one vector per element, so overplotted timeseries
  stacks and graph “hairballs” render fast and honestly. The fallback is
  skipped under a warped coordinate system
  ([`coord_polar()`](https://r-vellum.github.io/vellumplot/reference/coord_polar.md)
  /
  [`coord_trans()`](https://r-vellum.github.io/vellumplot/reference/coord_trans.md)),
  which keeps the vector path. (Area / ribbon datashading is not yet
  available, pending area-fill support in vellum.)

- **`mark_datashade(spread = )`** exposes vellum’s post-aggregation
  spreading: `NULL` (default, raw output), a positive integer for a
  fixed pixel radius
  ([`vellum::spread()`](https://r-vellum.github.io/vellum/reference/spread.html)),
  or `"auto"` for density-adaptive dilation
  ([`vellum::dynspread()`](https://r-vellum.github.io/vellum/reference/dynspread.html)).
  Datashaded lines and segments default to `"auto"` so single-pixel
  marks stay visible.

- **Continuous and binned colour scales now interpolate perceptually
  (Oklab) by default.** A colour ramp built from a plain colour vector
  (e.g. `scale_color_gradient(low, high)` or
  `scale_color_continuous(palette = c(...))`) is blended in the
  perceptually-uniform Oklab space instead of sRGB, so it no longer
  passes through muddy, over-dark midtones or drifts in hue — the ramp
  and its legend colourbar read evenly. Designed perceptual palettes
  (the `batlow` default,
  [`hcl.colors()`](https://rdrr.io/r/grDevices/palettes.html) names) are
  already uniform and are unchanged. Set
  `options(vellumplot.color.interpolation = "srgb")` (or `"lab"`) to
  restore the old behaviour. Gradient *fills* opt in per gradient with
  `linear_gradient(..., interpolation = "oklab")` (passed through to
  vellum).

- **Error bars and line ranges are now interactive.**
  [`mark_errorbar()`](https://r-vellum.github.io/vellumplot/reference/mark_boxplot.md)
  and
  [`mark_linerange()`](https://r-vellum.github.io/vellumplot/reference/mark_boxplot.md)
  thread a declared `data_id`/`tooltip`/`hover_group` through to their
  drawn segments, so each bar is keyed to its datum — it appears in
  `scene_model()` and
  [`plot_provenance()`](https://r-vellum.github.io/vellumplot/reference/plot_provenance.md)
  and carries a `data-key` in the SVG, ready for hover/click/select in a
  widget (a bar’s cap segments share the bar’s key).
  [`mark_boxplot()`](https://r-vellum.github.io/vellumplot/reference/mark_boxplot.md)
  already keyed each box by its category; this completes the statistical
  marks. A mark with no interactivity declared is unchanged.

- **Two more shapes in
  [`scale_shape()`](https://r-vellum.github.io/vellumplot/reference/scale_shape.md).**
  The `shape` aesthetic’s default palette now extends to
  `"triangle_down"` (a downward triangle) and `"star"` (a five-pointed
  star) after the original six, so a mapped `shape` covers up to eight
  levels without an explicit scale, and both are accepted as
  `scale_shape(values=)`. Requires the accompanying `vellum` dev
  version. (A constant `shape = "star"` on a mark already worked once
  vellum gained the shape.)

## vellumplot 0.4.0

### New features

- **Categorical datashading in one call.**
  [`mark_datashade()`](https://r-vellum.github.io/vellumplot/reference/mark_datashade.md)
  now accepts a mapped discrete `color`/`fill` aesthetic and shades
  **categorically** (datashader’s `count_cat`): each category is
  aggregated separately and every cell is coloured by the count-weighted
  average of the category hues it holds, opacity by density — so you see
  which category dominates where, and where they mix, **with a colour
  legend**. Category hues come from the usual discrete colour scale
  (`scale_color_*()` apply). This replaces the old idiom of stacking one
  datashade layer per category with `blend = "screen"`. New
  `span`/`clip` arguments clamp the density range (absolute limits or
  percentiles) so a few extreme cells don’t flatten the rest. Requires
  the accompanying `vellum` dev version.

- **[`mark_image()`](https://r-vellum.github.io/vellumplot/reference/mark_image.md)
  draws images at data points.** A new mark places a bitmap image
  (e.g. a country flag or company logo) at each `(x, y)`, replacing the
  usual point marker. `src` is a column of local file paths or one
  constant path, and `size` sets the height in millimetres (the width
  follows each image’s native aspect ratio). Requires the suggested
  `magick` package
  ([\#33](https://github.com/r-vellum/vellumplot/issues/33)).

- **[`coord_trans()`](https://r-vellum.github.io/vellumplot/reference/coord_trans.md)
  — nonlinear display transforms.** Warps the *display* of one or both
  position axes after the scale has trained, so gridlines bunch up and
  straight lines curve while the axis keeps its original data-value
  labels (unlike `scale_*(trans=)`, which rescales the data and relabels
  in transformed space). Each of `x`/`y` takes a transform name
  (`"log10"`, `"sqrt"`, `"identity"`) or a `scales::transform_*()`
  object, e.g. `coord_trans(y = "log10")`. Supports the common marks
  (points, lines, areas/ribbons, bars, tiles, smooths, text, …);
  segment/interval, boxplot, edges, and raster/datashade marks are not
  warped yet and raise a clear error under
  [`coord_trans()`](https://r-vellum.github.io/vellumplot/reference/coord_trans.md).

- **[`mark_violin()`](https://r-vellum.github.io/vellumplot/reference/mark_violin.md)
  and
  [`mark_ridgeline()`](https://r-vellum.github.io/vellumplot/reference/mark_violin.md)
  no longer clip at the edges.** The position scales are now trained to
  include each mark’s drawn footprint – the full kernel-density support
  for a violin, and the ridge height (`scale`) above the top category
  for a ridgeline – so the tallest ridge and the density tails are no
  longer cropped by the panel. Explicit axis limits still take
  precedence.

- **Marginal distributions with
  [`add_marginal()`](https://r-vellum.github.io/vellumplot/reference/add_marginal.md).**
  A new plot modifier draws a density or histogram of the panel’s `x`
  variable along the top edge and of its `y` variable along the right
  edge, each sharing the scatter’s axis so they line up (the vellumplot
  analogue of `ggExtra::ggMarginal()`). Pick the distribution with
  `type = "density"` / `"histogram"`, the edges with `sides` (`"t"`,
  `"r"`, `"tr"`), and the extent with `size`; `group = TRUE` splits each
  marginal by a discrete `color`/`fill` mapping in the matching palette.
  It reads `x`/`y` from the first plain (identity-stat) layer and reuses
  the existing density/bin stats, so no axes or legends are duplicated.
  This version supports a single panel only (an error is raised with
  facets, a non-Cartesian coordinate system, or a locked aspect ratio).

- **Positional constants now render.** A bare literal on a coordinate
  channel (e.g. `mark_segment(x = i, y = 0, xend = i, yend = value)` for
  a lollipop baseline) is now treated as a constant-valued *coordinate*
  rather than a style param, so it populates the layer’s values and
  trains the position scale. Previously `y = 0` was dropped from scale
  training, collapsing each segment’s start onto its end (zero-length,
  invisible), and a segment-only plot errored with “Every layer needs an
  x and y encoding”. Segment/edge endpoints (`xend` / `yend`) now also
  extend the axis domain, so a segment-only plot derives its range from
  both ends. Affects the positional channels `x`, `y`, `xend`, `yend`,
  `xmin`, `xmax`, `ymin`, `ymax`.

- **Faster
  [`mark_sf()`](https://r-vellum.github.io/vellumplot/reference/mark_sf.md)
  on large maps.** Non-interactive sf layers now batch all features that
  share a resolved fill/colour into a single grob per style group
  (polygons into one `evenodd` `path_grob`, lines into one NA-separated
  `lines_grob`), instead of one grob per feature, and the layer’s
  bounding box is computed in a single linear pass rather than by
  growing coordinate vectors. On a 40k-polygon grid this cut scene
  compilation from ~24s to ~0.8s. Interactive layers (those declaring
  `data_id` / `tooltip` / `hover_group`) are unchanged — they still emit
  one keyed grob per feature so every feature stays addressable. Note:
  because a batched polygon group is filled with one `evenodd` rule, two
  same-fill features that *overlap* would cancel in the overlap region
  (the same property a self-overlapping `MULTIPOLYGON` already has);
  disjoint features — every real choropleth and coverage map — are
  unaffected.

### Bug fixes

- **`linetype` now works on stroked marks.**
  [`mark_segment()`](https://r-vellum.github.io/vellumplot/reference/mark_segment.md),
  [`mark_linerange()`](https://r-vellum.github.io/vellumplot/reference/mark_boxplot.md),
  [`mark_rule()`](https://r-vellum.github.io/vellumplot/reference/mark_point.md),
  [`mark_errorbar()`](https://r-vellum.github.io/vellumplot/reference/mark_boxplot.md),
  [`mark_rug()`](https://r-vellum.github.io/vellumplot/reference/mark_ecdf.md),
  [`mark_edges()`](https://r-vellum.github.io/vellumplot/reference/mark_graph.md),
  and
  [`mark_contour()`](https://r-vellum.github.io/vellumplot/reference/mark_contour.md)
  (and `annotate("segment", ...)`) previously ignored `linetype` and
  always drew solid lines; they now honour it, consistent with
  [`mark_line()`](https://r-vellum.github.io/vellumplot/reference/mark_point.md)
  ([\#30](https://github.com/r-vellum/vellumplot/issues/30)).

- **`annotate("rect", ...)` honours infinite bounds.** A bound of
  `-Inf`/`Inf` (e.g. `xmin = -Inf, xmax = Inf` for a full-width band)
  now extends the rectangle to the panel edge, matching ggplot2, instead
  of silently rendering nothing
  ([\#29](https://github.com/r-vellum/vellumplot/issues/29)).

- **Continuous labels no longer group thousands by default.** A default
  continuous axis or legend now renders 4-digit-plus values without a
  grouping separator, so years and IDs read `2010` instead of `2 010`
  ([\#27](https://github.com/r-vellum/vellumplot/issues/27)). Pass
  explicit `labels` to restore grouping.

- **More inputs fail fast.** A `design` layout area must be a solid
  rectangle (and
  [`area()`](https://r-vellum.github.io/vellumplot/reference/area.md)
  requires `t <= b`, `l <= r`); a per-row interactivity value
  (`tooltip`/`data_id`/…) must be length 1 or the data’s row count; and
  [`add_marginal()`](https://r-vellum.github.io/vellumplot/reference/add_marginal.md)
  requires a cleanly numeric column. Each now errors clearly instead of
  silently mis-rendering.

- **Clearer alt text for grid facets.** A
  [`facet_grid()`](https://r-vellum.github.io/vellumplot/reference/facet_wrap.md)
  plot’s automatic alt text now distinguishes the row and column
  variables (e.g. “Faceted by rows cyl, columns am”) instead of running
  them together.

- **Compositions can be themed.**
  [`theme()`](https://r-vellum.github.io/vellumplot/reference/theme_gray.md)
  now accepts a composition (from \[concat()\] / \[hconcat()\] /
  \[vconcat()\]) and styles its figure-level chrome — the
  title/subtitle/caption bands, the collected legend, panel spacing, and
  tags. Previously a composition’s figure chrome always used the default
  theme. Each sub-plot still carries its own theme.

- **Gradient fills fail clearly on marks that don’t support them.** A
  `fill = linear_gradient(...)` is painted by
  [`mark_area()`](https://r-vellum.github.io/vellumplot/reference/mark_area.md),
  [`mark_ribbon()`](https://r-vellum.github.io/vellumplot/reference/mark_area.md),
  and
  [`mark_bar()`](https://r-vellum.github.io/vellumplot/reference/mark_point.md);
  on any other mark it now raises a clear error instead of leaking an
  undefined paint into the renderer.

- **Inputs are validated up front.**
  [`theme()`](https://r-vellum.github.io/vellumplot/reference/theme_gray.md)
  now checks `panel.spacing`, `plot.margin`, `aspect.ratio`, and
  `axis.ticks.length` (and rejects `NA`/`Inf` in any numeric setting);
  [`vplot()`](https://r-vellum.github.io/vellumplot/reference/vplot.md)
  checks `width`/`height` the way it already checked `dpi`; a discrete
  `shape`/`linetype` scale with more categories than its palette errors
  instead of silently reusing a glyph; and a binned colour scale given
  fewer than two breaks errors instead of crashing in
  [`colorRampPalette()`](https://rdrr.io/r/grDevices/colorRamp.html).
  Valid input is unaffected.

- **Legends read consistently.** A horizontal (top/bottom) continuous
  colour legend now draws the `NA` key that the vertical one always did.
  `guide_legend(reverse = TRUE)` now actually flips a continuous
  colourbar (previously a silent no-op) and no longer desyncs a binned
  colour scale’s boundaries from its swatches. A merged colour+shape
  legend’s swatches are now tagged for interactive highlight/select.
  Minor gridlines past the outermost breaks use the local break spacing
  at each end, so they sit correctly when breaks are unevenly spaced.

- **Numeric facets order numerically.** Faceting on a numeric variable
  now orders panels `1, 2, 10` rather than the lexicographic `1, 10, 2`;
  multi-variable facets order by each variable’s own type.

- **Log/reversed axes.** Bars and areas on a `scale_*(trans = "log10")`
  (or `"sqrt"`) axis draw from the axis floor instead of a degenerate
  shape (the zero baseline that maps to `-Inf` is clamped into the
  trained range). A descending limit such as `ylim(hi, lo)` on a
  bar/area is no longer silently un-reversed by the zero baseline.

- **Grouped histogram density.** `after_stat(density)` /
  `after_stat(prop)` on a grouped histogram or bar now normalizes per
  group (each group integrates/sums to 1), matching ggplot2, rather than
  dividing by the grand total.

- **Clearer errors instead of silent surprises or crashes.**
  [`coord_trans()`](https://r-vellum.github.io/vellumplot/reference/coord_trans.md)
  rejects a `"reverse"` transform (a no-op there — use
  `scale_*(trans = "reverse")`) and rejects bar/area marks on a
  nonlinearly transformed axis (a zero baseline has no place on a log
  display). Histogram / 2-D bin / hexbin stats abort cleanly on all-`NA`
  input instead of a cryptic [`seq()`](https://rdrr.io/r/base/seq.html)
  error.
  [`mark_raster()`](https://r-vellum.github.io/vellumplot/reference/mark_tile.md)
  and z-surface contours reject a grid with a duplicated cell
  (previously a silent transparent/`NA` hole). Composition auto-tags
  continue past 26 sub-plots (`Z`, `AA`, `AB`, …) instead of `NA`.

- **[`mark_area()`](https://r-vellum.github.io/vellumplot/reference/mark_area.md)
  now stacks.** `mark_area(position = ...)` was silently ignored; it
  gains a `position` argument (`"stack"` default, plus `"fill"` and
  `"identity"`), so areas sharing an `x` with a mapped `fill`/`color`
  combine into a band instead of overlapping from the zero baseline. An
  area with no fill mapping is unchanged.

- **Mapped aesthetics that were silently dropped now take effect.** A
  mapped `fill` on
  [`mark_label()`](https://r-vellum.github.io/vellumplot/reference/mark_text.md)
  colours the label background (previously it always fell back to
  white); a mapped or constant `alpha` is honoured per category/tick by
  [`mark_violin()`](https://r-vellum.github.io/vellumplot/reference/mark_violin.md),
  [`mark_ridgeline()`](https://r-vellum.github.io/vellumplot/reference/mark_violin.md),
  [`mark_contour()`](https://r-vellum.github.io/vellumplot/reference/mark_contour.md),
  [`mark_contour_filled()`](https://r-vellum.github.io/vellumplot/reference/mark_contour.md)
  and
  [`mark_rug()`](https://r-vellum.github.io/vellumplot/reference/mark_ecdf.md)
  (previously collapsed to one value or ignored), and
  [`mark_rug()`](https://r-vellum.github.io/vellumplot/reference/mark_ecdf.md)
  also honours a mapped `color`.

- **British spelling works everywhere.**
  `hover_colour`/`selected_colour` are now recognised as interactivity
  arguments (previously only the American spelling was), and
  [`mark_bin2d()`](https://r-vellum.github.io/vellumplot/reference/mark_tile.md)/[`mark_hex()`](https://r-vellum.github.io/vellumplot/reference/mark_tile.md)
  no longer add a default count fill when a British `colour =` is
  supplied.

- **[`vgraph()`](https://r-vellum.github.io/vellumplot/reference/vgraph.md)
  warns on a layout-column clash.** A vertex/edge attribute named
  `x`/`y` (or `xend`/`yend`) is overwritten by the layout coordinates;
  that used to happen silently and now emits a warning naming the
  attribute.

## vellumplot 0.3.0

- Adopted vellum’s renamed `vl_*` graphics primitives (`vl_gpar()`,
  `vl_unit()`, `vl_viewport()`), which no longer mask grid.

- **NA legend keys for `size` / `shape`.** A mapped `size` or `shape`
  aesthetic whose data contains missing values now shows an “NA” key (as
  the colour scales already did). Also fixes a crash: NA in a `shape`
  mapping previously errored (`Unknown point shape: NA`) — it now draws
  as a neutral circle.

- **2-D density contours.**
  [`mark_contour()`](https://r-vellum.github.io/vellumplot/reference/mark_contour.md)
  draws iso-density contour lines of a 2-D point cloud and
  [`mark_contour_filled()`](https://r-vellum.github.io/vellumplot/reference/mark_contour.md)
  fills the bands between them (coloured by level automatically). By
  default the field is a kernel density estimate (via
  [`MASS::kde2d()`](https://rdrr.io/pkg/MASS/man/kde2d.html)); map a `z`
  aesthetic to contour a supplied surface over a regular `x`/`y` grid
  instead. Contour tracing uses the `isoband` package (both `isoband`
  and `MASS` are Suggests).

- **Binned position scales.**
  [`scale_x_binned()`](https://r-vellum.github.io/vellumplot/reference/scale_x_binned.md)
  /
  [`scale_y_binned()`](https://r-vellum.github.io/vellumplot/reference/scale_x_binned.md)
  cut a continuous axis into bins — ticks at the bin boundaries, each
  datum drawn at its bin centre — reusing the binned-colour
  classification (`style`/`n`, or explicit `breaks`).
  [`mark_bar()`](https://r-vellum.github.io/vellumplot/reference/mark_point.md)
  sizes to the bin width.

- **Rich and multi-line text labels.**
  [`mark_text()`](https://r-vellum.github.io/vellumplot/reference/mark_text.md)
  now carries rich labels through to the renderer instead of flattening
  them: map `label = md(<expr>)` for a per-datum styled label
  (bold/italic/super-/subscript/colour), and plain labels may contain
  newlines (`\n`) to wrap onto stacked lines. Requires vellum’s
  development version.
  ([`mark_label()`](https://r-vellum.github.io/vellumplot/reference/mark_text.md)’s
  background box does not yet support rich labels.)

- **Accessibility (alt text).** Every compiled plot is now an accessible
  image by default.
  [`plot_alt()`](https://r-vellum.github.io/vellumplot/reference/plot_alt.md)
  returns a plot’s text alternative — an author-written string from the
  new `labs(alt = )`, or a prose summary vellumplot generates from the
  spec (chart type, x/y/colour/size mappings, observation count,
  faceting). At the compile seam the plot **title** becomes the scene’s
  accessible name and this alt text becomes its description, so
  [`render_plot()`](https://r-vellum.github.io/vellumplot/reference/render_plot.md)
  output carries `role="img"` + `<title>`/`<desc>` in SVG and a tagged
  `Figure` with `Alt` in PDF (via vellum). See the new *Accessibility*
  article. Requires vellum’s development version (\>= 0.1.1.9000) for
  the accessible SVG/PDF backend.

- **British spelling.** `mark_*(colour = )` is now honoured as an alias
  for `color` (previously the mapping was silently dropped and no colour
  scale was trained). Added `scale_colour_*()` aliases for the
  `scale_color_*()` family.

- **Faithful alt text.** The auto-generated description now matches what
  the plot actually renders: it honours `scale_*(name = )` axis/legend
  titles, names the implicit “count” axis of a count bar, and describes
  a network graph by its node and edge counts instead of its
  (meaningless) layout x/y axes.

## vellumplot 0.2.1

Consumes `vellum`’s new compound `native + mm` unit (requires vellum \>=
0.1.1).

- **Label nudges**:
  [`mark_text()`](https://r-vellum.github.io/vellumplot/reference/mark_text.md)
  /
  [`mark_label()`](https://r-vellum.github.io/vellumplot/reference/mark_text.md)
  gain `nudge_x` / `nudge_y` (in millimetres, `+x` right / `+y` up) that
  shift a label by an exact absolute distance, device-resolved so the
  nudge is constant regardless of scale or panel aspect.
- **Device-exact drop shadows**:
  [`shadow()`](https://r-vellum.github.io/vellumplot/reference/shadow.md)’s
  `x` / `y` offset is now an absolute distance in **millimetres** (was a
  panel-relative npc fraction), so a drop shadow stays the same physical
  distance and is isotropic on non-square panels. Defaults changed
  accordingly (a small down-right drop). Replaces the previous
  npc-fraction workaround.

Device-space dodge (`mark_bar`) and jitter (`mark_point`) remain
data-space for now; converting them to the compound unit is deferred (it
changes existing rendered output and needs snapshot review).

## vellumplot 0.2.0

Grammar-breadth release: new scales, mapped aesthetics, legend control,
and distribution marks, closing the most conspicuous gaps versus
ggplot2.

### Scales & axes

- **Date/time scales**:
  [`scale_x_date()`](https://r-vellum.github.io/vellumplot/reference/scale_x_date.md)
  /
  [`scale_x_datetime()`](https://r-vellum.github.io/vellumplot/reference/scale_x_date.md)
  /
  [`scale_x_time()`](https://r-vellum.github.io/vellumplot/reference/scale_x_date.md)
  (and `y` twins) with `date_breaks` (interval strings like
  `"3 months"`) and `date_labels` (strftime formats). `Date`/`POSIXct`
  columns still get a sensible date axis automatically.
- **New mapped aesthetics**:
  [`scale_alpha()`](https://r-vellum.github.io/vellumplot/reference/scale_alpha.md)
  (continuous opacity) and
  [`scale_linetype()`](https://r-vellum.github.io/vellumplot/reference/scale_linetype.md)
  (discrete line types), each drawn per element with its own legend.
  `alpha` mapped to data now varies opacity (previously constant-only);
  `linetype` applies to
  [`mark_line()`](https://r-vellum.github.io/vellumplot/reference/mark_point.md)
  /
  [`mark_step()`](https://r-vellum.github.io/vellumplot/reference/mark_area.md).
- **Identity scales**:
  [`scale_color_identity()`](https://r-vellum.github.io/vellumplot/reference/scale_color_identity.md),
  [`scale_fill_identity()`](https://r-vellum.github.io/vellumplot/reference/scale_color_identity.md),
  [`scale_size_identity()`](https://r-vellum.github.io/vellumplot/reference/scale_color_identity.md),
  [`scale_shape_identity()`](https://r-vellum.github.io/vellumplot/reference/scale_color_identity.md),
  [`scale_alpha_identity()`](https://r-vellum.github.io/vellumplot/reference/scale_color_identity.md),
  [`scale_linetype_identity()`](https://r-vellum.github.io/vellumplot/reference/scale_color_identity.md)
  — use data values verbatim, no legend.
- **Limit shortcuts**:
  [`xlim()`](https://r-vellum.github.io/vellumplot/reference/lims.md),
  [`ylim()`](https://r-vellum.github.io/vellumplot/reference/lims.md),
  and
  [`lims()`](https://r-vellum.github.io/vellumplot/reference/lims.md).
- **Legend control**:
  [`guides()`](https://r-vellum.github.io/vellumplot/reference/guides.md)
  with `guide = "none"` (hide a legend), `guide_legend(reverse = TRUE)`
  (reverse key order), and `guide_legend(title=)`.

### Marks & stats

- **Distribution marks**:
  [`mark_ecdf()`](https://r-vellum.github.io/vellumplot/reference/mark_ecdf.md)
  (empirical CDF step),
  [`mark_rug()`](https://r-vellum.github.io/vellumplot/reference/mark_ecdf.md)
  (marginal ticks),
  [`mark_qq()`](https://r-vellum.github.io/vellumplot/reference/mark_ecdf.md) +
  [`mark_qq_line()`](https://r-vellum.github.io/vellumplot/reference/mark_ecdf.md)
  (quantile-quantile plot).
- **Density-shape marks**:
  [`mark_violin()`](https://r-vellum.github.io/vellumplot/reference/mark_violin.md)
  (mirrored density per category),
  [`mark_ridgeline()`](https://r-vellum.github.io/vellumplot/reference/mark_violin.md)
  (overlapping per-category densities), and
  [`mark_dotplot()`](https://r-vellum.github.io/vellumplot/reference/mark_violin.md)
  (binned, stacked dots). Violin and ridgeline carry per-category
  provenance.

### Not yet implemented (still planned)

2-D density / contour (`mark_contour`/`stat_density_2d`);
position-binned scales (`scale_x_binned`);
[`coord_trans()`](https://r-vellum.github.io/vellumplot/reference/coord_trans.md)
and free non-position scales across facets; triple-merge legends
(colour+shape+size) and NA keys for size/shape.

## vellumplot 0.1.1

- New exported
  [`plot_provenance()`](https://r-vellum.github.io/vellumplot/reference/plot_provenance.md):
  returns the compiled-scene provenance table — one record per emitted
  mark grob, tying each low-level primitive back to the data rows and
  trained scales that produced it, with an `id` that matches the grob’s
  `data-vellum-id` in SVG and the `id` column of
  [`vellum::scene_model()`](https://r-vellum.github.io/vellum/reference/scene_model.html).
  This is the first public consumer of the provenance metadata
  (previously internal), the substrate for interactivity, linked views,
  and accessibility.
- Row-key provenance is now refined per element for the line, area,
  ribbon, step, text, and boxplot marks (previously only
  point/bar/tile/segment/sf/ edges), so a record’s `rows` resolve to the
  actual data rows an element draws rather than the whole layer. See the
  scene-contract vignette in `vellum`.

## vellumplot 0.1.0

First release. vellumplot is a declarative, pipe-first grammar of
graphics that compiles an inspectable spec into a `vellum` scene, with
faceting, coordinate systems, and multi-plot composition. Everything
below ships in this first release.

### Features

- **Interactivity declarations** (host-agnostic; inert on a static
  render). Any `mark_*()` accepts reserved per-row args `data_id`,
  `tooltip`, and `hover_group` (tidy-eval expressions). They flow into
  the vellum scene as per-element keys/metadata — `data_id` becomes the
  SVG `data-key` and both surface in
  [`vellum::scene_model()`](https://r-vellum.github.io/vellum/reference/scene_model.html)
  — the foundation a companion widget uses for hover/select/linking. A
  plot without them compiles and renders exactly as before. Applies to
  `stat = "identity"` marks (points, bars, tiles, segments, edges,
  hexbins, polar bars) and to
  [`mark_sf()`](https://r-vellum.github.io/vellumplot/reference/mark_sf.md)
  — each sf feature (polygon/linestring/point) becomes an addressable,
  keyed element.

- **Per-element interaction styling**: marks also accept `hover_color`
  and `selected_color` (constant or column-mapped), carried into the
  scene so a host (`vellumwidget`) outlines each element in its own
  colour on hover/select — overriding the widget-wide theme.

- **Interactive discrete legends**: when a plot maps a discrete
  `color`/`shape` scale and declares interactivity, each legend swatch
  is tagged with the data series it represents, and every mark carries
  its series membership. A host (`vellumwidget`) uses this to make
  swatches highlight/select their whole series. Inert on a static render
  and when no interactivity is declared.

- **Auto-display**: printing a plot (or composition) draws it into the
  active graphics device — the RStudio / Positron Plots pane, or a
  knitr/Quarto chunk — like ggplot2 (via
  [`vellum::display()`](https://r-vellum.github.io/vellum/reference/display.html)).
  [`summary()`](https://rdrr.io/r/base/summary.html) shows the
  inspectable spec tree instead;
  [`render_plot()`](https://r-vellum.github.io/vellumplot/reference/render_plot.md)
  still writes a file.

- [`vplot()`](https://r-vellum.github.io/vellumplot/reference/vplot.md)
  starts an inspectable, serializable `PlotSpec`.

- **Output resolution**: `vplot(dpi =)` sets the authored resolution and
  `render_plot(dpi =)` overrides it per render, so an exported PNG’s
  pixel dimensions are `width * dpi` by `height * dpi`. Compositions
  inherit the first sub-plot’s `dpi` (or take an explicit
  `concat(dpi =)`).

- Marks:
  [`mark_point()`](https://r-vellum.github.io/vellumplot/reference/mark_point.md),
  [`mark_line()`](https://r-vellum.github.io/vellumplot/reference/mark_point.md),
  [`mark_rule()`](https://r-vellum.github.io/vellumplot/reference/mark_point.md)
  (reference lines via `xintercept` / `yintercept`), and
  [`mark_bar()`](https://r-vellum.github.io/vellumplot/reference/mark_point.md)
  (uses explicit `y` heights, or counts rows per category when `y` is
  omitted).

- Encodings captured with tidy evaluation: `x`, `y`, `color`/`fill`,
  `size`, `shape`, `alpha`. Scalar values become constant aesthetics.

- Scales:
  [`scale_x_continuous()`](https://r-vellum.github.io/vellumplot/reference/scale_x_continuous.md)
  /
  [`scale_y_continuous()`](https://r-vellum.github.io/vellumplot/reference/scale_x_continuous.md)
  (linear and `log10`) with auto-trained domains and ggplot-style
  expansion; **discrete (band) position scales** are trained
  automatically for categorical `x`/`y` (bars);
  [`scale_color_continuous()`](https://r-vellum.github.io/vellumplot/reference/scale_color_continuous.md)
  (perceptual ramp),
  [`scale_color_discrete()`](https://r-vellum.github.io/vellumplot/reference/scale_color_continuous.md)
  (qualitative palette), and a trained **size scale** for a mapped
  `size`.

- Guides: trained x/y axes (breaks, labels, titles), a grey panel with
  white gridlines, and a legend area that **stacks multiple guides** — a
  colour legend (continuous gradient bar or discrete swatches) and a
  size legend.

- **Legend layout** is measured in millimetres: each guide is sized to
  its content (a title line above one row per key), the row pitch is
  driven by the key’s drawn size so large bubble keys never overlap, and
  the guide block is centred in the legend track. Titles sit directly
  above their keys, horizontal (top/bottom) legends pack keys tightly
  instead of spreading them across the full width, and a vertical legend
  uses the full figure height.

- **Legend keys match the mark**: a colour legend draws the glyph the
  plot actually uses — a filled circle for point layers, a short line
  for line-like layers (line/step/smooth/segment/…), and a filled square
  for bar/area/tile/ polygon layers — instead of always a square swatch.

- **Legend geometry is themeable**:
  `theme(legend.key.size=, legend.spacing=, legend.margin=)` set the
  key/swatch side, the gap between stacked guides, and the inset around
  the legend block (all in millimetres).

- Continuous colour bars now carry **white break ticks** aligned to
  their labels, on both vertical and horizontal (top/bottom) legends.

- **Merged legends**: mapping one variable to two aesthetics draws a
  single legend whose keys carry both encodings — discrete `colour` +
  `shape` become coloured shape keys; continuous `colour` + `size`
  become colour-graded, size-graduated points. Merging follows ggplot2’s
  rule (same title and breaks/levels); give one scale a different
  `name=` to keep them separate.

- Layering: multiple marks on one panel, with scales trained across all
  layers.

- **Faceting**: `facet_wrap(~var)` and `facet_grid(rows ~ cols)` split
  the data into a panel grid with facet strips and aligned, shared axes.

- **Scale resolution**
  ([`resolve_scale()`](https://r-vellum.github.io/vellumplot/reference/resolve_scale.md)
  / `facet_*(scales=)`): position scales are shared across panels by
  default; opt into `"free_x"` / `"free_y"` / `"free"` (independent per
  panel) for per-panel ranges and axes.

- **Statistical transforms**:
  [`mark_histogram()`](https://r-vellum.github.io/vellumplot/reference/mark_histogram.md)
  (bin a continuous variable into count bars) and
  [`mark_smooth()`](https://r-vellum.github.io/vellumplot/reference/mark_histogram.md)
  (an `"lm"` fit drawn as a line with an optional confidence ribbon).
  [`mark_bar()`](https://r-vellum.github.io/vellumplot/reference/mark_point.md)
  with no `y` uses the count stat. Map computed variables with
  [`after_stat()`](https://r-vellum.github.io/vellumplot/reference/after_stat.md),
  e.g. `y = after_stat(density)`.

- **Position adjustments** (`position =`): grouped bars **stack** by
  default; `"dodge"` places them side by side and `"fill"` normalises
  each group to 1. `mark_point(position = "jitter")` spreads overlapping
  points.

- **Datashading**:
  [`mark_datashade()`](https://r-vellum.github.io/vellumplot/reference/mark_datashade.md)
  aggregates a large point cloud into a density raster (via
  [`vellum::datashade()`](https://r-vellum.github.io/vellum/reference/datashade.html))
  that fills the panel — cost independent of point count.
  `mark_point(auto = TRUE)` switches to this automatically above ~50k
  rows.

- **More marks**: areas/ribbons
  ([`mark_area()`](https://r-vellum.github.io/vellumplot/reference/mark_area.md),
  [`mark_ribbon()`](https://r-vellum.github.io/vellumplot/reference/mark_area.md)),
  steps
  ([`mark_step()`](https://r-vellum.github.io/vellumplot/reference/mark_area.md)),
  intervals
  ([`mark_errorbar()`](https://r-vellum.github.io/vellumplot/reference/mark_boxplot.md),
  [`mark_linerange()`](https://r-vellum.github.io/vellumplot/reference/mark_boxplot.md),
  [`mark_segment()`](https://r-vellum.github.io/vellumplot/reference/mark_segment.md)),
  [`mark_boxplot()`](https://r-vellum.github.io/vellumplot/reference/mark_boxplot.md),
  tiles/heatmaps
  ([`mark_tile()`](https://r-vellum.github.io/vellumplot/reference/mark_tile.md),
  [`mark_raster()`](https://r-vellum.github.io/vellumplot/reference/mark_tile.md)),
  2-D binning
  ([`mark_bin2d()`](https://r-vellum.github.io/vellumplot/reference/mark_tile.md),
  [`mark_hex()`](https://r-vellum.github.io/vellumplot/reference/mark_tile.md)),
  [`mark_text()`](https://r-vellum.github.io/vellumplot/reference/mark_text.md)
  /
  [`mark_label()`](https://r-vellum.github.io/vellumplot/reference/mark_text.md),
  and pie/donut shortcuts
  ([`mark_pie()`](https://r-vellum.github.io/vellumplot/reference/mark_pie.md),
  [`mark_donut()`](https://r-vellum.github.io/vellumplot/reference/mark_pie.md)).

- **More statistical transforms**:
  [`mark_density()`](https://r-vellum.github.io/vellumplot/reference/mark_tile.md)
  (kernel density),
  [`mark_summary()`](https://r-vellum.github.io/vellumplot/reference/mark_boxplot.md)
  (aggregate `y` per category), in addition to the histogram / binning /
  smooth stats. Map computed variables with
  [`after_stat()`](https://r-vellum.github.io/vellumplot/reference/after_stat.md).

- **Coordinate systems**:
  [`coord_cartesian()`](https://r-vellum.github.io/vellumplot/reference/coord_cartesian.md)
  (view-window zoom),
  [`coord_flip()`](https://r-vellum.github.io/vellumplot/reference/coord_cartesian.md),
  [`coord_fixed()`](https://r-vellum.github.io/vellumplot/reference/coord_cartesian.md)
  /
  [`coord_equal()`](https://r-vellum.github.io/vellumplot/reference/coord_cartesian.md)
  (aspect lock), and
  [`coord_polar()`](https://r-vellum.github.io/vellumplot/reference/coord_polar.md)
  (pie / coxcomb / radar).

- **Themes**:
  [`theme_gray()`](https://r-vellum.github.io/vellumplot/reference/theme_gray.md)
  (default),
  [`theme_minimal()`](https://r-vellum.github.io/vellumplot/reference/theme_gray.md),
  [`theme_bw()`](https://r-vellum.github.io/vellumplot/reference/theme_gray.md),
  [`theme_classic()`](https://r-vellum.github.io/vellumplot/reference/theme_gray.md),
  [`theme_void()`](https://r-vellum.github.io/vellumplot/reference/theme_gray.md),
  and
  [`theme()`](https://r-vellum.github.io/vellumplot/reference/theme_gray.md)
  for ad-hoc overrides (panel background, gridlines, text, strip
  background, legend position, margins).

- **Effects & paints**: stroked and point marks take a layer
  `effects = list(...)` argument —
  [`glow()`](https://r-vellum.github.io/vellumplot/reference/glow.md)
  (neon halo),
  [`outline()`](https://r-vellum.github.io/vellumplot/reference/outline.md)
  (contrasting halo for legibility), and
  [`shadow()`](https://r-vellum.github.io/vellumplot/reference/shadow.md)
  (drop / ambient).
  [`linear_gradient()`](https://r-vellum.github.io/vellumplot/reference/gradients.md)
  /
  [`radial_gradient()`](https://r-vellum.github.io/vellumplot/reference/gradients.md)
  can be used as a `fill` value (area / ribbon / bar), and
  [`theme_cyberpunk()`](https://r-vellum.github.io/vellumplot/reference/theme_gray.md)
  ties glow + gradients + a neon palette into the
  [mplcyberpunk](https://github.com/dhaitz/mplcyberpunk) look.

- **Hand-drawn (“sketch”) rendering**:
  [`sketch()`](https://r-vellum.github.io/vellumplot/reference/sketch.md)
  (re-exported from vellum) gives any geometry mark a wobbly,
  hachure-filled [Rough.js](https://roughjs.com) look via a `sketch =`
  argument. Unlike a layer effect it is a *geometry* property, generated
  natively in the engine, so it is exact, cross-backend, and works in
  PDF. It rides three levels, most-specific-wins: a mark’s `sketch =`,
  an
  [`element_line()`](https://r-vellum.github.io/vellumplot/reference/element.md)
  /
  [`element_rect()`](https://r-vellum.github.io/vellumplot/reference/element.md)
  `sketch =` slot, or the plot-wide
  [`theme_sketch()`](https://r-vellum.github.io/vellumplot/reference/theme_sketch.md)
  one-liner (hand-drawn gridlines, axes, ticks, marks and legend keys on
  a paper background). `sketch = NA` forces an element crisp; text is
  never sketched (pair a handwriting font).

- **Composition**:
  [`hconcat()`](https://r-vellum.github.io/vellumplot/reference/concat.md),
  [`vconcat()`](https://r-vellum.github.io/vellumplot/reference/concat.md),
  [`concat()`](https://r-vellum.github.io/vellumplot/reference/concat.md),
  and
  [`wrap_plots()`](https://r-vellum.github.io/vellumplot/reference/concat.md)
  arrange several plots on a grid; the aligned path lines up panel edges
  and can **collect guides** across sub-plots.
  [`inset()`](https://r-vellum.github.io/vellumplot/reference/inset.md)
  overlays a plot, and
  [`compose_annotation()`](https://r-vellum.github.io/vellumplot/reference/compose_annotation.md)
  adds figure-level titles and auto-tags (`A`, `B`, …).

- **Repeat**:
  [`repeat_()`](https://r-vellum.github.io/vellumplot/reference/repeat_.md)
  replicates a plot across a set of fields, zipping one or more
  encodings to produce a composition.

- **Blend modes**: marks take a `blend =` argument (the CSS
  `mix-blend-mode` set — `"multiply"`, `"screen"`, `"darken"`, …). The
  layer composites as one isolated group against the panel and earlier
  layers, e.g. two overlapping translucent layers under `"multiply"`.

- **Spatial**:
  [`mark_sf()`](https://r-vellum.github.io/vellumplot/reference/mark_sf.md)
  draws the geometry column of an `sf` object as a map layer (polygons /
  lines / points), with
  [`coord_sf()`](https://r-vellum.github.io/vellumplot/reference/coord_sf.md)
  to reproject to a target CRS and lock the map aspect ratio;
  [`scale_fill_binned()`](https://r-vellum.github.io/vellumplot/reference/scale_fill_binned.md)
  /
  [`scale_color_binned()`](https://r-vellum.github.io/vellumplot/reference/scale_fill_binned.md)
  bin a continuous fill/colour into discrete classes for choropleths.

- **Network**:
  [`vgraph()`](https://r-vellum.github.io/vellumplot/reference/vgraph.md)
  starts a node-link diagram from an `igraph` graph — it runs a layout
  (stress majorization by default, via `graphlayouts`;
  `"sparse_stress"`, `"backbone"`, `"fr"`, `"circle"`, … or a
  matrix/function), builds a node and an edge table, and locks the
  aspect with a void theme.
  [`mark_edges()`](https://r-vellum.github.io/vellumplot/reference/mark_graph.md)
  draws edges (straight, batched; reciprocal/parallel edges offset off
  the centre line, self-loops nested, optional `arrow`),
  [`mark_nodes()`](https://r-vellum.github.io/vellumplot/reference/mark_graph.md)
  the vertices, and
  [`mark_node_text()`](https://r-vellum.github.io/vellumplot/reference/mark_graph.md)
  the labels — with a fixed edges-under-nodes draw order. Edges are
  capped exactly at each endpoint’s node boundary (per vertex, at any
  resolution), so arrowheads land on the node edge.
  [`scale_edge_width()`](https://r-vellum.github.io/vellumplot/reference/scale_edge_width.md)
  maps a weight to edge width with its own legend. `igraph` /
  `graphlayouts` are optional (`Suggests`).

- Output: `render_plot(plot, path)`; `vellum::render(plot, path)` and
  `print(plot)` also work. The compiler is registered on vellum’s
  `as_vellum_scene()` seam.

### Under the hood

- **Compiled-scene provenance** (foundation for interactivity /
  accessibility / linked views): every emitted mark grob now carries a
  globally-unique, stable `id` (surfacing as `data-vellum-id` in SVG),
  and the compiler builds a serializable row-key / scale-ref table — one
  record per grob tying it back to the data rows and trained scales that
  produced it — carried on the compiled scene as
  `attr(scene, "vellumplot_provenance")`. Populated on every compile;
  additive metadata only (raster/PDF output is byte-for-byte unchanged).
- **Continuous integration**: GitHub Actions run `R CMD check` (R
  release/devel/oldrel on Linux + macOS, with the Rust toolchain the
  `vellum` backend needs), including a nightly run against `vellum`’s
  `main` to catch cross-layer breaks early, plus a pkgdown build.

### Not yet implemented (planned)

Reactivity, 2-D contour stats, and the algebraic `*` / `+` layer
combinators. Independent *non-position* (colour/size) scales across
facets are not yet supported (those legends stay shared). On the network
side, community hulls and alternative idioms (arc/matrix/hive) are
deferred.
