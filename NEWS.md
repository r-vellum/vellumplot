<!-- NEWS.md is maintained by https://fledge.cynkra.com, contributors should not edit this file -->

# vellumplot (development version)


# vellumplot 0.31.0

## Breaking changes

- `guide_legend()` on a binned or continuous colour scale draws one key per break, as in ggplot2 (#738). For one key per class, use `guide_bins()`; drop `guide_legend()` to get the stepped bar or colour bar back.

- Binned scales take one label per break, as in ggplot2, and a labels function gets the breaks (#720). Pass one label per break where you passed one per class.

- An explicit NA factor level, or NA inside discrete `limits`, keeps its place, label and `na.value` colour, as in ggplot2 (#719).

## Features

- `print()` lays a default-size plot out at the size of the device it draws in, and again when RStudio's or Positron's Plots pane is resized, so labels wrap for the new size (#718).

- `spec_to_vegalite()` frames the plot title as `theme(plot.title.position)` aligns it (#735).

## Performance

- A small plot compiles about a third faster than in 0.30.0: the default theme is built once and resolved themes are reused (#726), axes and panel viewports are built without re-checking arguments (#737), and vellum 0.23.0 measures text faster. Compositions build each of their plots once per compile instead of once per layout pass (#725).

## Bug fixes

### Layout and titles

- A long title over a `coord_fixed()` or `coord_polar()` panel wraps inside the page instead of running off it (#736).

- Text fitted to an aspect-locked panel measures the panel in its aspect, not as a square (#729).

- `annotate()` as the first layer no longer titles the axes with its constants (#728).

- Date breaks in a composition cell, inset or table sparkline are fitted to the box the plot is drawn in (#723).

### Guides and alt text

- `guide_colourbar()` and `guide_coloursteps()` draw no NA key, as in ggplot2 (#724).

- `plot_alt()` describes a `mark_dotplot()` drawn with other layers by its bins and stacks when it is the main layer (#721).

### Vega-Lite

- `spec_to_vegalite()` exports a layer's own data as that layer's inline data (#730), and `spec_to_vegalite()` and `spec_from_vegalite()` handle views whose layers have their own data or sorts as Vega-Lite draws them (#734).

- `spec_from_vegalite()` reads a line with a step interpolation as `mark_step()` (#731), reads a datum on any mark's channel as a constant (#732), and orders a discrete axis and its missing values as Vega-Lite sorts them (#733).

## Dependencies

- vellumplot requires vellum 0.23.0 (#739).


# vellumplot 0.30.0

This release brings more defaults in line with ggplot2. Plots may look different from 0.29.0: check the breaking changes below. vellumplot now requires vellum 0.22.0 (#717).

## Breaking changes

- Breaking change: the plot title, subtitle and caption align with the panels by default, as in ggplot2, and `theme(plot.title.position = "plot")` aligns them with the whole plot (#706).

- Breaking change: binned colour and fill scales draw a stepped colour bar by default, as ggplot2's `guide_coloursteps()`. Use `guides(fill = guide_legend())` for one swatch per class (#707).

- Breaking change: the viridis scales draw viridisLite's colours and every viridisLite `option`, as ggplot2 (#676).

- Breaking change: an ordered factor mapped to `color` or `fill` gets the viridis palette by default, as in ggplot2 (#668).

- Breaking change: `mark_dotplot()` bins by dot density and draws dots one bin wide that touch, on a 0-1 count axis, as `geom_dotplot()` (#701).

- Breaking change: `mark_contour_filled()` and `mark_density_2d_filled()` bands get ggplot2's ordered interval levels and a discrete legend (#666).

- Breaking change: `mark_label()` boxes are as tall and as padded as `geom_label()` boxes (#665).

- Breaking change: `position_nudge()` shifts in the axis's transformed units, as in ggplot2 (#646).

- Breaking change: `coord_radial(direction = )` reverses the angle for any given direction, as in ggplot2 4 (#644).

- Breaking change: `spec_from_vegalite()` reverses the levels of a discrete y that has no `reverse`, so it draws them top down as Vega-Lite does. This includes JSON exported by vellumplot 0.29.0 or earlier (#694).

## Features

- `position_nudge()` takes one shift per row of the data, as ggplot2, and `mark_text()` and `mark_label()` take a nudge per row, also in facets (#683, #667).

- `compose_annotation()` takes `alt`, the alt text of a composition (#698).

## Bug fixes

### Text and labels

- `mark_text()` places each label by its own `hjust` and `vjust`, resolves "inward" and "outward" by position, and lines up and spaces multi-line labels as ggplot2 does (#693, #681, #680).

- `mark_text()` and `mark_label()` draw a `family` or `fontface` column per label, and leave out a label of size 0 instead of failing (#672, #691).

- `mark_label()` draws its text in `family` and `fontface` and places the box with `hjust` and `vjust`, as `geom_label()` does (#658).

- `mark_label()` legend keys are sized like the label boxes, in the layer's font, and key a mapped `size`, `linewidth` or `linetype` with boxed letters, as `draw_key_label()` does (#682, #664).

- An `md()` title, subtitle or caption draws inline math with spaces once, not once per word (#687).

- A plot knitted more than once to an HTML page gets its own SVG title, description and clip ids each time (#703).

### Marks, stats and positions

- `mark_step(direction = "mid")` steps halfway between `x` values, as `geom_step()`, and an unknown direction is an error (#686).

- `mark_boxplot()` draws its boxes `width` wide instead of ignoring `width`, as ggplot2 (#677).

- `mark_signif()` shows a p-value with as many digits as keep it on its side of each star threshold, labels one below machine precision `p < 2.22e-16`, and widens the y-axis to hold its top bracket's label (#700, #684, #678).

- `position_nudge()` moves box plots, violins, intervals, ridgelines and significance brackets along a discrete axis, as ggplot2 (#660).

- `position_dodge()` draws a bar whose group is missing rightmost at its x, and `position_stack()` and `position_fill()` put a missing group at the bottom of the stack, as ggplot2 (#669, #651).

- `mark_smooth()` and other stats that drop their layer in one facet panel name that panel in the warning (#647).

### Scales, axes and layout

- `scale_colour_continuous()`, `scale_colour_gradient()` and the other continuous colour scales read a lone string given first as the legend title, as ggplot2, and refuse a colour typo (#659, #679).

- A numeric intercept on a date or date-time axis keeps its date breaks and the data's time zone (#670).

- A `date_breaks` interval far finer than the range is thinned before its breaks are built, and warns once for each axis drawn (#663).

- `theme(strip.placement = )` places the right strips of `facet_grid()` around a secondary y axis, and each plot of a composition row keeps its own placement, as ggplot2 (#653).

- End tick labels of an independently laid-out composition overhang into its title and caption bands, as in an aligned one (#662).

### Specs, provenance and Vega-Lite

- `plot_verify()` verifies a plot with per-row nudges against its data, and `plot_manifest()` lists only the plot's own columns (#711, #689).

- `mark_label()` text links only to the rows of the labels it draws in `plot_provenance()` (#708).

- `plot_alt()` describes a `mark_dotplot()` as a dot plot with its bins and tallest stack (#709).

- `spec_from_json()` and `spec_from_vegalite()` refuse an untrusted setting of the wrong type, value or range, naming its field (#649), and `from_spec()` warns when its `data` lacks the column of a per-row nudge (#690).

- `spec_to_vegalite()` exports more of a plot: nudges (as `dx`/`dy` on text marks), `mark_step()` directions, bars and areas in position, rule intercepts (missing, dates, date-times, variables, rule-only plots), box plot outlines and outliers, histogram bins as Vega bins them, quarterly date labels and integer constants (#712, #688, #710, #648, #675, #654, #674, #685, #655, #692, #656, #650, #671).

- `spec_to_vegalite()` reports what it cannot draw: a jittered position, box plot outliers that Vega-Lite fills in another colour, and nudges it cannot export (#713, #688).

- `spec_from_vegalite()` imports a layer's own inline data, reports view transforms it does not apply, orders a discrete y by a null or one-value `sort` and over every layer on y, draws each bin of a binned colour scale in Vega-Lite's colour and reads a null value as `NA` (#714, #715, #673, #671).

### Other

- `render_all()` words its errors about `paths` for plots, not scenes (#697).

## Performance

- `mark_label()` draws turned labels about 15 times faster, their boxes in one grob (#695).

- An axis with a thousand tick labels draws about ten times faster (#661).

## Documentation

- `?render_all` says that on macOS plots render in turn unless `workers` is given (#704).

- The "Differences from ggplot2" article explains that `mark_text()` and `mark_label()` sizes are in points and default to 8, and that `mark_signif()` shows more digits near a star threshold than ggsignif (#652, #702).

- The Vega-Lite section of "Specs and agents" explains how date-times in a named time zone export (#657).

# vellumplot 0.29.0

This release brings many defaults closer to ggplot2. Plots may look different from 0.28.0: check the breaking changes below.

## Breaking changes

### Scales and axes

- Breaking change: numeric, date and time axes compute their breaks over the padded range and draw breaks in the padding, as ggplot2 (#564, #605).

- Breaking change: axis ticks point out of the panel and take the room ggplot2 gives them (#523).

- Breaking change: `scale_size()` maps values to the marker's area over ggplot2's default range (#526).

- Breaking change: `scale_*_manual()` pairs unnamed `values` with explicit `breaks` in order, as ggplot2 does (#499).

- Breaking change: `scale_x_continuous()` and `scale_y_continuous()` refuse `limits` that are not numbers and accept a function of the trained range; `scale_x_date()`, `scale_x_datetime()` and `scale_x_time()` refuse limits that are not two values of the scale's class (#555, #561).

- Breaking change: `scale_x_reverse()` and other transformed continuous scales refuse dates and date-times, as ggplot2 (#566).

- Breaking change: `dup_axis()` repeats the primary axis title by default, as ggplot2's `derive()`, and `sec_axis()` aborts when its transformation is undefined over part of the axis range (#520, #599).

### Mappings and marks

- Breaking change: a mapping whose length is neither 1 nor the number of rows aborts instead of being recycled, and mappings such as `mean()` or `cut()` are evaluated on the whole layer data, not per facet panel or animation state, as in ggplot2 (#506, #509).

- Breaking change: a missing `shape` draws no point, with a blank legend key, as in ggplot2 (#503).

- Breaking change: a `color` outlines the bands of `mark_contour_filled()` and the cells of `mark_hex()` and `mark_bin2d()` instead of replacing their fill (#597).

- Breaking change: `mark_violin()` sizes its violins by area by default, as ggplot2, with a new `scale` argument (#484).

- Breaking change: `mark_density()` titles its density axis "density" and refuses both `x` and `y`, as ggplot2 (#562).

- Breaking change: `mark_label()` draws ggplot2 4.0's box border, with `border_color`, `label_padding` and `label_r` to change it, and its legend keys draw a boxed letter, as `draw_key_label()` does (#604, #611).

### Coords, facets and layout

- Breaking change: bars along the radius of `coord_polar()` and `coord_radial()` take 90% of their band, as in ggplot2 (#521).

- Breaking change: `coord_radial()` takes `reverse` as ggplot2 4, and its deprecated `direction = -1` reverses the angle as there (#624).

- Breaking change: `facet_grid()` takes `rows` and `cols` as ggplot2 does, and both facet functions take `vars()` and column names, including non-syntactic ones (#528).

- Breaking change: `facet_wrap()` drops the columns no panel reaches, and errors when `ncol * nrow` holds fewer cells than panels, as ggplot2 (#588, #613).

- Breaking change: `concat()` and `wrap_plots()` lay out plots in patchwork's default grid (#589).

### Specs

- Breaking change: `spec_from_json()`, `from_spec()` and the MCP server refuse R code outside an allowlist unless `trusted = TRUE` (#495).

- Breaking change: `spec_from_vegalite()` reads date-times on a local scale, and DateTime objects without `utc: true`, in local time (#540).

## Features

- `coord_cartesian()`, `coord_flip()`, `coord_fixed()`, `coord_trans()`, `coord_sf()` and `coord_radial()` take `expand`, as ggplot2 (#500, #593, #612).

- Secondary axes take their own guide from `guides(x.sec = , y.sec = )` and `sec_axis(guide = )`; `scale_x_discrete()` and the date and time scales take `sec.axis`; `as_spec()` and `spec_to_json()` write secondary axes (#548, #600, #603).

- `scale_x_continuous()`, `scale_x_date()` and the other continuous and date position scales read a lone string given first as the axis title, as ggplot2 (#635).

- `scale_x_date()`, `scale_x_datetime()` and `scale_x_time()` take `date_minor_breaks` (#565).

- `scale_colour_date()` and its siblings set date breaks, labels and limits on colour, fill, size and alpha (#485).

- `theme()` sets tick lengths per axis side and styles minor ticks with `axis.minor.ticks.*` elements, as in ggplot2 (#492).

- `mark_density()` draws a horizontal density when only `y` is mapped or with `orientation = "y"`, and computes `count`, `scaled`, `ndensity`, `wdensity` and `n` for `after_stat()` (#557, #563, #577).

- `mark_label()` maps `linewidth` and `linetype` on its border and takes `text_color`, as ggplot2 4.0's `geom_label()` (#621).

- `plot_provenance()` and `provenance_join()` map each drawn element to the rows it draws (#560).

- `spec_to_json()` saves per-row tooltips and other interactive arguments that name a column or a constant (#532).

- `spec_to_vegalite()` passes the `%-d`, `%_d` and `%0d` padding flags of `date_labels` through to Vega-Lite (#585).

## Bug fixes

### Scales, axes and legends

- An `hms` column trains a time scale labelled with clock times, on an axis and on a colour, fill, size or alpha legend, and `spec_to_json()` keeps it (#519, #531).

- Stats such as `mark_histogram()` and `mark_density()` keep dates, date-times and times of day, so their axes label them as ggplot2 does (#554).

- `scale_x_time(date_breaks = )` steps a time-of-day axis by its interval; date and time scales check `date_breaks` and `date_minor_breaks` when the scale is built, suggesting intervals such as "30 mins" (#556, #578, #636).

- A function as `limits` on a position scale, also on a free facet scale, removes the rows outside its limits before the stat, as ggplot2 (#579, #583).

- Discrete scales call a `breaks` function with their levels, and discrete legends show an NA key exactly when the data has missing values that `limits` or `breaks` do not leave out, as ggplot2 (#486, #498).

- Binned colour, fill and size scales refuse dates, as ggplot2 does (#494).

- Log10 axes label breaks as ggplot2 does, writing `1e+03` rather than `1000` when fixed notation would be wider (#632).

- Secondary axes work with free `facet_grid()` scales, label their breaks with the primary axis's digits, and put `guide_axis_logticks()` at their own values; `dup_axis()` repeats minor ticks only from its scale's own `guide` (#491, #567, #601, #602).

- `guides(x.sec = , y.sec = )` and `sec_axis(guide = )` warn when a secondary axis keeps the default axis guide, naming `coord_radial()` there (#522, #552).

- Axis ticks use butt caps, so they end at their length; `theme(axis.line = element_line())` draws a black axis line under the default theme; `theme_cyberpunk()` draws a bare axis line in its light foreground colour (#536, #549, #553).

### Marks and positions

- Colour-mapped marks, and layers whose rows differ in `alpha`, `linetype` or `linewidth`, paint overlapping elements in row order, as ggplot2 does; `mark_text()` and `mark_label()` labels paint in row order, each in its own colour, alpha and size (#551, #574, #575).

- `fill = NA` leaves bars, areas, tiles, polygons and the other filled marks hollow, as ggplot2 (#576).

- `mark_point(shape = NA)` removes its points with the "Removed n rows" warning, as ggplot2 does (#508).

- `mark_label()` turns its box and text by `angle`, as ggplot2's `geom_label()` does (#607).

- `mark_density()` evaluates each curve over the trained x scale, so fixed facets share one range (#529).

- `mark_pie()` and `mark_donut()` without a `value` abort with a message naming it (#496).

- `mark_bar()` bars and `mark_tile()` tiles wider than their band widen a discrete axis, as ggplot2 (#547, #590).

- `position_nudge()` moves every mark along a discrete axis and widens it, and moves both ends of a bar nudged along its length, as ggplot2 (#591, #617, #620).

### Coords and facets

- `coord_trans()` pads its axes in the transformed space, so a log axis over a wide positive range no longer errors (#610).

- `coord_cartesian(expand = FALSE)` fills an `NA` limit on a discrete axis from the end bar's edge, as ggplot2 (#616).

- `coord_radial()` draws a partial arc from `start` to `end` and pads a discrete angle or radius by 0.6 of a band; `coord_polar()` and `coord_radial()` draw ticks on the radius axis, as ggplot2 (#487, #546, #595).

- `facet_grid()` with free scales draws axes only on the outer panels, and `facet_wrap()` lays out three panels in one row, as ggplot2 (#535, #537).

- Top facet strips sit between a secondary x axis and the panels, and `theme(strip.placement = )` moves them outside it, as ggplot2 (#631).

### Specs and provenance

- `spec_from_json()` checks every layer's fields against the data, refuses unknown stats, empty facets, malformed inline dates, unknown time zones, scale limits that are not two values and date intervals the axis cannot step by, naming the field (#533, #538, #550, #637).

- `spec_from_json()` and `spec_from_vegalite()` read dates strictly, take epoch milliseconds and month names, keep a date-time's local time zone, and read a facet on a non-syntactic column such as `a-b` (#534, #545).

- `spec_to_json()` and `spec_to_vegalite()` serialise date and date-time scale limits and breaks (#497).

- Untrusted specs resolve scale transforms only from scales, refuse more than 1,000 scale breaks or labels, and refuse a constant layer setting of the wrong type (#606, #627, #628).

- `spec_diagnose()` and `plot_lint()` warn about a selection that `condition()`, `filter_by()` or `bind_scale()` uses but nothing declares (#504).

- Plots with repelled labels keep their provenance, and `provenance_join()` gives unkeyed labels and lines their own pixel boxes (#581, #582).

### Vega-Lite export and import

`spec_to_vegalite()` output now draws in Vega-Lite much as vellumplot draws the plot, and `spec_from_vegalite()` reads more of it back:

- colours: default mark colours, default discrete colours and continuous gradients, constant colours as hex, `na.value`, the midpoint of `scale_colour_gradient2()`, binned colours as a threshold scale, identity colours as a null scale, and a mark's `color`, `fill` and `stroke` read back as constants (#488, #501, #512, #513, #524, #527, #539, #586, #625, #633);
- fill and outline kept apart on bars, areas, tiles, pies, bordered points and box plots, with stroke width and opacity (#502, #511, #543, #570, #584, #619);
- point shapes Vega can draw, sizes as the areas vellumplot draws, discrete and date or time size scales, and non-vellumplot size stops read back (#489, #517, #542, #544, #571);
- bins of histograms and `mark_freqpoly()`, stack order, `mark_pie()` and `mark_donut()` as arcs with their hole, and rules at a constant intercept as a datum (#594, #596, #615, #622, #623, #626, #630);
- axes: explicit `breaks`, open-ended limits, `labs()` titles, ticks and `date_labels` of date and time-of-day axes, UTC labelling and named time zones, `date_minor_breaks`, and quantitative axes without invented limits (#514, #515, #516, #530, #541, #573, #592, #598, #642);
- level order: facet and discrete levels with missing values last, `sort` arrays, and the "NA" label (#490, #493, #518);
- field names with dots or brackets, such as `Sepal.Length`, and hidden legends (#507, #618).

## Performance

- `mark_point()` compiles large layers about five times faster by parsing each distinct shape once (#505).

- Date and time scales keep at most 1,000 of the breaks a very fine `date_breaks` or `date_minor_breaks` interval gives, with a warning, instead of running for minutes (#638).

- `animate()` calls a position scale's `limits` function once for the range of all the data (#641).

- `spec_from_vegalite()` reads long columns of local date-times quickly (#572).

## Documentation

- The "Differences from ggplot2" article explains that `linewidth` is in lwd units, that `alpha` fades outlines and `mark_label()` borders and text, that a discrete axis is padded by half a band, and that a `limits` function giving a free panel descending limits reverses its axis (#510, #580, #608, #609, #614, #640).

- `scale_x_date()` and the date colour scales say that `date_labels` flags such as `"%-d"` print literally on macOS and Windows (#639).

## Build system, external dependencies

- vellumplot requires vellum 0.21.0 (#643).

# vellumplot 0.28.0

## Breaking changes

- A named `scale_*_manual()` palette uses its names as the default limits, as
  in ggplot2: levels it does not name are left out of the legend and drawn in
  `na.value`. To keep every level in the legend, name every level in `values`
  or pass `limits`. A partly named `values` is now matched by name and its
  unnamed values are ignored; name every value, or drop all names to match by
  position (#460, #450).

- A date or date-time mapped to `color` or `fill` gets a continuous scale with
  a colourbar and date labels, as in ggplot2, instead of one key per value. Use
  `factor(date)` or an explicit discrete scale to keep one key per date
  (#461).

- `pattern_hatch()` turns its lines counter-clockwise from horizontal, as
  `pattern_stripe()` does at the same `angle`. A hatch at an angle other than
  0 or 90 is mirrored compared with before; negate the angle to keep the old
  look. This needs vellum 0.20.0, which vellumplot now requires (#451, #483).

## New features

- `theme()` styles secondary-axis ticks on their own with `axis.ticks.x.top`
  and `axis.ticks.y.right`, and `dup_axis()` repeats the primary axis's minor
  ticks, as in ggplot2 (#478, #482).

- `mark_violin()`, `mark_dotplot()` and `mark_ellipse()` use a mapped
  `weight`, as in ggplot2 (#440).

- `mark_violin()` and `mark_ridgeline()` take a bandwidth `bw` (#434).

## Minor improvements and fixes

- `coord_polar()` spans its angle and radius axes over exactly their data
  range, as ggplot2 does (#431).

- Stacked bars under `coord_polar(theta = "y")` sweep their total on the angle
  scale, and unstacked bars sweep an angle that shows their value, as in
  ggplot2 (#466, #444).

- Polar bars follow a transformed length scale such as `scale_y_sqrt()` (#465).

- A pie from `mark_bar(x = 1)` under `coord_polar(theta = "y")` draws instead
  of failing (#442).

- `mark_bar(position = "dodge")` and `"dodge2"` place bars side by side, and a
  constant `mark_bar(width =)` narrows bars, under `coord_polar()` and
  `coord_radial()` (#428, #427).

- `mark_bar()` with a discrete `y` draws each bar from 0 to its level, in
  Cartesian and polar coordinates (#429, #443).

- `spec_from_json()` loads a polar spec saved without `expand` with its padded
  axes (#445).

- `mark_smooth()` chooses its method and default formula once per layer and
  says which; `method = "gam"` fits by REML with a shrinkage spline; it falls
  back to `lm` with a message when mgcv is not installed; and it skips a group
  its model cannot fit with a warning, all as ggplot2 does (#447, #432, #464,
  #436).

- `mark_ridgeline()` smooths all its ridges with one joint bandwidth and scales
  them against the panel's tallest density, as ggridges does (#455, #463).

- An unused factor level no longer warns that a grouped stat or
  `mark_summary()` skips it (#435, #448).

- `mark_outlier_label()` on a discrete x judges and places outliers per x
  category (#438).

- `mark_contour()` with a `z` surface leaves out grid positions a log axis
  cannot show instead of failing (#437).

- A stat mark keeps its other interactivity arguments when `data_id` varies
  within an element, and warns that it drops it (#439).

- `animate()` gives each stat warning once per animation instead of once per
  keyframe (#456).

- `spec_to_vegalite()` writes each field's Vega-Lite `type`, so numeric and
  date axes stay continuous; keeps the order of factor levels; and exports a
  bar chart's counts, weighted sums and horizontal orientation (#446, #462,
  #430).

- `spec_from_vegalite()` reads a bar's `mark.orient`, and ignores it when an
  aggregate or binned channel fixes the bar direction (#449, #457).

- `spec_to_json()` and `spec_to_vegalite(json = TRUE)` write every number
  exactly (#453).

- `summary()` shows a pattern or gradient fill as the call that builds it,
  with its stops, coordinates and other non-default arguments (#454, #458).

- An axis keeps a break that sits exactly on either end of the data range
  (#470).

- `guide_legend(nested = TRUE)` above or below the panels wraps into rows
  instead of being left out (#477).

- `mark_*()` ignores arguments no mark reads, with ggplot2's warning, and an
  unnamed argument in a mark's `...` gives an error naming the mark and the
  argument's position (#441, #452).

- `mark_count()` messages name `mark_count()` instead of `mark_point()` (#433).


# vellumplot 0.27.0

## Breaking changes

- `breaks = NULL` hides the breaks on every scale, as in ggplot2: no ticks,
  labels or grid lines on an axis, and no legend for a legend scale. It used
  to compute the default breaks; omit the argument or pass `waiver()` for those
  (#426).

- Free facet scales under `coord_flip()` free the axis as drawn, as in
  ggplot2: `scales = "free_x"` now frees the horizontal axis, which shows the
  `y` aesthetic. Swap `"free_x"` and `"free_y"` on flipped plots to keep the
  old result; `resolve_scale(x =, y =)` also refers to the drawn axes.
  `facet_grid(space =)` now works with `coord_flip()` (#411).

- `scale_x_binned()` and `scale_y_binned()` gain `show.limits` and, as in
  ggplot2, no longer tick the outer bin edges by default; use
  `show.limits = TRUE` for the old look. Explicit `breaks` are framed by
  `range(data, breaks)`: every break is kept and the outer bins run to the
  data's extremes (#418).

- Edge-width and edge-alpha scales drop values outside their limits, as in
  ggraph: an edge with an out-of-limits width is no longer drawn. The new
  `oob` argument of `scale_edge_width()` and `scale_edge_alpha()` brings back
  the old look with `oob = "squish"` (#413).

## New features

- `scale_color_continuous()` and `scale_fill_continuous()` take `na.value`
  (#412).

- Scale and `coord_trans()` transforms accept every scales transform name,
  such as `"exp"` and `"reciprocal"`; decreasing transforms run their axis as
  in ggplot2 (#417).

- New article "Differences from ggplot2" lists where vellumplot deliberately
  differs from ggplot2 and how to get the ggplot2 result (#415).

## Minor improvements and fixes

- Lines, paths, steps and frequency polygons with a continuous colour colour
  each segment from its start vertex, as in ggplot2, so colours along such
  lines shift by half a segment (#425).

- Colours mapped to `NA` and `NA` `mark_rule()` intercepts are removed with
  the "Removed n rows" warning, and a line or step drops a removed end row
  before it is drawn (#414).

- `mark_abline()` removes a line missing its slope or intercept with a warning
  (#423).

- Scales accept `breaks = waiver()` and compute the default breaks (#416).

- Default axis and legend labels switch to scientific notation for huge and
  tiny values (#420).

- A horizontal `guide_coloursteps()` without `barwidth` shortens to fit the
  legend and thins its labels instead of dropping the legend (#421).

- The alt text of a math label reads braces, compound fractions and n-th roots
  correctly (#419).


# vellumplot 0.26.0

## Breaking changes

* A scale's default `oob` censors, as in ggplot2. On a position scale, rows
  outside `limits` are removed with a warning before the stat, and lines and
  areas break there. Use `oob = "keep"` for the old behaviour, or
  `coord_cartesian()`, which no longer censors, to zoom. A continuous colour
  or fill outside `limits` takes `na.value`, a size, or a segment's
  linewidth, outside them draws nothing (the row is removed with the
  warning), and an alpha outside them draws the mark opaque. A line or step
  keeps a censored linewidth inside a series and drops it at the ends (see
  below). Binned scales still squish.

* After the stat, only layers that draw one element per row (bars, points,
  text, tiles) are censored again; lines, areas, densities, smooth bands and
  contours are clipped. A `mark_rule()` outside the limits is removed with
  the warning, as ggplot2 removes a `geom_hline()`; `mark_abline()` is not
  censored, and `spec_to_vegalite()` does not export the censoring.

* Fill legend entries are keyed by their aesthetic: a fill legend's swatch
  keys (`legend:color:<v>`, as reported to Shiny inputs) become
  `legend:fill:<v>`, bivariate and binned fill included, so a screen reader
  names the series "fill". A fill legend merged with a colour legend keeps
  `legend:color:<v>`. Collected legends of one variable on colour in one
  cell and on fill in another no longer highlight each other's marks.

* `mark_histogram()`, `mark_freqpoly()` and `mark_bin2d()` lay their bins over
  the trained range of the panel's position scale, as ggplot2 does, so facet
  panels share breaks and other layers or `limits` widen the bins.

* These bin stats remove rows outside the scale's limits before binning,
  unless `oob` squishes or keeps them.

* `mark_bin2d()` lays its bins by ggplot2 4.0's `geom_bin_2d()` rule (width
  range / (`bins` - 1), aligned to 0), so its counts match ggplot2's.

* Stats on a transformed position scale compute in transformed space, as in
  ggplot2: bins, hexes, smooths, quantiles, ellipses, hulls, contours,
  densities, dot plots, summaries and `add_marginal()`. Window lines
  (`mark_line(window =)`) still compute on the data values.

* On a transformed scale, `binwidth`, `boundary` and `center` (histograms,
  dot plots) and `width`/`height` (2-D bins, hexes) are in transformed units;
  `breaks` stay in data units.

* `mark_boxplot()`, `mark_halfeye()`, `mark_interval()` and
  `mark_outlier_label()` summarise in transformed space on a transformed value
  axis, so a log axis applies the 1.5 IQR rule to the logged values. On
  `scale_y_binned()` they summarise the binned values.

* `mark_bin2d()` returns its cell edges as `xmin`, `xmax`, `ymin` and `ymax`.

* A stat output on a transformed scale that falls outside the transform's
  range stops at the axis origin instead of folding back.

* Stacking (`position = "stack"` / `"fill"`) on a transformed value axis adds
  the transformed heights, as ggplot2 does.

* `labels = NULL` on a scale hides its labels, as in ggplot2. The default of
  every scale's `labels` is now `waiver()` (new); pass `waiver()` or drop the
  argument to get the computed labels.

* The binned scales (`scale_*_steps*()`, `_fermenter()`, `_viridis_b()`,
  `scale_*_binned()` with the default style, `scale_size_binned()`) no longer
  label their outer class boundaries (the limits), as in ggplot2. The classic
  styles (`"quantile"`, `"jenks"`, ...) still label every boundary.

* The new `show.limits = TRUE` on the binned scales labels the limits again;
  `show.limits` of `guide_coloursteps()` and `guide_bins()` now defaults to
  `NULL`, following the scale.

* A numeric column on an axis with an explicit discrete scale is drawn as
  categories, as in ggplot2, when every layer on the axis can draw categories.

* `mark_histogram()` and `mark_freqpoly()` abort when the binned position is
  discrete or when both `x` and `y` are mapped, as ggplot2's `stat_bin()`
  does, with error class `vellumplot_stat_bin_input`.

* `plot_manifest()`'s `spec_hash` for a plot with a pattern fill hashes the
  whole spec.

* `position_dodge2()` gives every row at an x its own slot, as ggplot2 does,
  leaves a lone element at full width, and honours a box plot's `padding`.

* `mark_violin()` dodges its groups by default (`position = "dodge"`), as
  ggplot2's `geom_violin()` does.

* `position_dodge()` and `position_dodge2()` without a `width` leave points,
  text, labels and ranges in place with a warning, as in ggplot2; an error
  bar or crossbar splits its own width instead of 90% of the band.
  `position_dodge2()` gains `width`.

* `position_nudge()` shifts a mark's whole x and y families (`xmin`, `xend`,
  ...), as ggplot2 does.

* Secondary axes draw tick marks, using the axis's `axis.ticks` element.

* Long axis titles, composition titles, subtitles and captions, and cell
  titles wrap to their room; one that does not fit even wrapped is left out
  with the overrun warning.

* A long `md()` title, subtitle or caption wraps by its rich runs, keeping
  each run's style; CJK text breaks between characters, as does a word longer
  than the line.

* A legend with more keys than its page has room for splits into columns
  (beside the panels) or rows (above or below) and is left out with the
  overrun warning when it still does not fit, including when its key columns
  would take more than two thirds of the width.

* A legend above or below the panels wraps its guides into rows, and one
  beside them wraps into columns that keep clear of the title bands.

* Legends that do not fit are left out with the overrun warning in aligned
  compositions (per cell, and the collected legend in the drop order) and in
  independent compositions, instead of squeezing the cells.

* In an independent composition with a collected legend beside its cells,
  identical cells get identical panels.

* `legend.justification` places a legend vertically beside the panels and
  horizontally above or below them; it was always centred.

* Rotated x and y tick labels hang from the ticks, as unrotated labels do.

* Unturned tick labels that collide thin by the overlap rule at any panel
  size. A secondary axis whose labels all thin away keeps its title.

* An independent composition counts nested-composition cells, measured
  without the legends they give up, when deciding whether to drop its title,
  subtitle and caption.

* An aspect-locked panel (`coord_fixed()`, a map, `aspect.ratio`) gives up
  the rows around it when squeezed, but not labels that would barely grow it,
  and warns once when it has almost no room.

* On a small polar panel the angle labels pull in to stay inside the panel,
  only when they need to; radius labels thin by the overlap rule.

* The secondary y axis of a `facet_wrap()` row with an empty last column is
  drawn beside the row's last panel.

* Graph keys no longer contain U+0001, which XML does not allow: edge keys
  join their parts with U+241E. Hosts matching the old separator must update.

* Composition cells use one key prefix, `"cell-<k>"`, in every layout, also
  in the provenance `panel` column and repel label names; hosts matching
  `subplot-` must match `cell-`.

* `inset()` plots and plots drawn as marks scope their mark keys
  (`"cell-<k>:inset-<j>:"`, `"mark-<m>:"`) and carry the unscoped key as
  their `join`.

* Viewports in compositions are scoped by cell, inset, nested composition or
  host mark: panels, strips, axes, plot frames, legends, marginals and the
  inset viewport itself (`"cell-2-strip-1-1"`, `"comp-<n>-legend"`). A lone
  plot keeps the unscoped names, except the inside-legend anchor below.

* Code that looks up composition or inset viewports (SVG `data-vellum-panel`,
  `scene_model()`'s `panels`, `vellum::why_size()`, `vellum::node_names()`)
  must use the scoped names: `"inset-1"` is now `"cell-1-inset-1"`, its
  panels `"cell-1-inset-1-panel-1-1"`.

* The inside-legend anchor viewport is `"legend-inside-anchor"` in every
  plot, lone plots included. Update vellumwidget along with these renames,
  for scoped plot backgrounds and legends.

* A free facet scale's axes are named per panel (`"axis-y-<row>-<col>"`).

* Each sparkline in a `vtable()` is drawn as its own cell, with scoped
  viewport names and mark keys.

* Newly aligned faceted cells draw into the shared grid: they have no
  `cell-<k>-plot` or `cell-<k>-plot-background` viewport, and their axis
  viewports are numbered by the grid (`cell-1-axis-y-7`, not `-2`).

* `hconcat()` and `vconcat()` error on other `concat()` arguments
  (`ncol`, `nrow`, the other axis's weights), on non-plots in `...` and on
  invalid weights.

* A bar, cross-bar or tile whose drawn edge reaches past a continuous limit
  is removed with the warning, as in ggplot2. A dodged element censored
  after the stat leaves its neighbours in their slots.

* `position_dodge2()` takes ggplot2's arguments in ggplot2's order (`width`,
  `preserve`, `padding`, `reverse`): `position_dodge2(0.2)` now sets the
  width, not the padding.

## New features

* `position_dodge2()` gains `preserve` and `reverse`, and `position_stack()`
  and `position_fill()` gain `reverse`, as in ggplot2.

* `mark_boxplot()` gains `varwidth`, sizing boxes by the square root of n.

* `facet_grid()` gains `space`, sizing panels by their scale ranges.

* `mark_histogram()` and `mark_freqpoly()` draw horizontally when `y` is
  mapped, and `mark_bar()` when `y` holds the categories (with no `x` or a
  numeric `x`), as in ggplot2. Both gain `orientation`.

* `mark_text()` and `mark_label()` accept `stat = "count"`, so
  `label = after_stat(count)` labels bars.

* `guide_coloursteps()` and `guide_bins()` typeset plotmath labels from a
  labelling function such as `scales::label_math()`.

* `mark_density()` gains `bw`, a number or a bandwidth rule name.

* `weight` weights `mark_bin2d()`, `mark_hex()`, `mark_smooth()`,
  `mark_quantile()`, `mark_ecdf()`, `mark_count()` and `mark_boxplot()`. A
  layer given a `weight` it does not use warns.

* `plot_lint()` reports the grammar rules on compositions and tables, naming
  the cell in each finding's node (#147).

* Faceted plots align in a composition when their panel grids line up.

* `scale_size()`, `scale_size_area()`, `scale_radius()`, `scale_alpha()` and
  `scale_linewidth()` gain `labels`.

* The binned colour scales and `scale_size_binned()` accept a labelling
  function for `labels`.

* `labels` on continuous position and colour scales accepts a labelling
  function such as `scales::label_percent()`, as in ggplot2.

* `mark_ribbon(y =, xmin =, xmax =)` draws a horizontal ribbon, set by the
  range or the new `orientation` argument.

* `hconcat()` takes `widths` and `vconcat()` takes `heights`; both take
  `width`, `height` and `dpi`.

* `scale_linewidth()` gains `oob`.

## Minor improvements and fixes

* `position_dodge2()` dodges elements whose extents overlap, as ggplot2
  does, not only those at the same x.

* A violin with `position = "identity"` is no longer dodged and padded:
  grouped violins overlap at full width, as in ggplot2.

* A category whose every row is missing a value keeps its slot on a
  discrete axis, as in ggplot2.

* `scale_x_reverse()` and `scale_y_reverse()` reverse the axis for
  descending `limits` too, as ggplot2 does.

* `mark_count()` without `x` or `y` errors naming the missing aesthetic.

* The "Removed n rows" warning for missing values reads "missing values or
  values outside the scale range", as ggplot2's does.

* A line or step drops a missing linewidth at either end of a series, and a
  segment a missing linewidth, with the "Removed n rows" warning.

* Histogram and frequency polygon binning is faster (#4).

* A plot that leaves out rows to fit its box is laid out once more instead of
  once per row, and text is measured once per compile.

* Plots with long or wrapped tick labels compile faster: text sizes are
  cached for the length of one compile.

* Partial limits on a reversed or transformed axis are filled in transformed
  space, as in ggplot2: `scale_x_reverse(limits = c(40, NA))` reaches down to
  the smallest value and the axis is drawn reversed.

* `mark_dotplot()`'s default bin width and `mark_hex()`'s cell size come from
  the panel's scale range, as in ggplot2, not the layer's own data range.

* A marginal histogram (`add_marginal(type = "histogram")`) bins over the
  panel's scale range, so its bins line up with the panel's axis.

* A bar, tile or rect with a missing bound is left out instead of being
  written to the SVG with `NaN` coordinates.

* The overrun warning of a composition with insets or plots drawn as marks
  lists each box's left-out rows together.

* The overrun warning says "Not enough height" when y tick labels thin away
  and "Not enough width" when x tick labels do.

* A polar inset whose box leaves its panel no room warns and leaves out its
  angle and radius labels instead of drawing an empty box.

* An aligned composition's `facet_wrap()` cell draws the axis under an
  incomplete column's last panel at the merged x-label row's height.

* A histogram or frequency polygon on a transformed count axis
  (`scale_y_log10()`, `scale_y_sqrt()`) draws instead of failing.

* Text set with `element_text(lineheight = )` is measured at that line pitch,
  so multi-line strips and titles get bands that fit their lines.

* A manual palette or labels named by level keep their names through
  `as_spec()` and `spec_to_json()`, so `from_spec()` restores the same plot;
  `spec_to_vegalite()` writes a named palette's levels as the scale domain.

* `pattern_hatch()` is a constant fill like the other pattern constructors,
  so `mark_bar(fill = pattern_hatch())` paints every bar with the hatch.

* `mark_histogram()` and `mark_freqpoly()` with `bins` and a `boundary` on a
  range end make bins of width range / `bins`, as ggplot2 does, and detect a
  range too narrow to split with `scales::zero_range()`.

* On an interactive plot, marks of a binned colour or fill scale carry the
  legend key of their class, so hovering, hiding or isolating a binned legend
  key in vellumwidget reaches them; a discrete fill legend beside a binned
  colour legend keys `fill:<level>` (#26).

* `as_spec()`, `spec_to_json()` and `from_spec()` round-trip pattern fills
  built with the `pattern_*()` constructors, as a constant `fill` or in
  `scale_pattern(values =)`; `spec_to_vegalite()` drops them with a note.

* Stacked or dodged text, labels and points along a discrete `y` stack along
  x and dodge along y, as in ggplot2, as does `position_jitterdodge()`;
  `mark_crossbar()` with only `xmin`/`xmax` draws horizontal boxes.

* A histogram or frequency polygon on `scale_x_reverse()` bins on the
  reversed axis, so `center`, `boundary` and `bins` give ggplot2's edges.

* `labels = waiver()` on any scale gives the default labels; on `dup_axis()`
  it formats the breaks afresh, while omitting `labels` repeats the primary's.

* The plain-text reading of plotmath (alt text, tooltips, widget payload)
  keeps common functions and symbols: `sqrt(x)` reads "√x",
  `hat(beta)` "β̂", `degree*C` "°C", `x %+-% y` "x ± y".

* A horizontal `guide_coloursteps()` centres its end labels on the bar ends
  and drops labels that would overlap on a short `barwidth`.

* A complete theme on a sparkline (`theme_bw(vsparkline(x))`) keeps the
  sparkline's own margin.

* The error for a secondary axis under an unsupported coord names that coord
  and says that `coord_cartesian()` and `coord_fixed()` take one.

* Under `theme_sketch()` the top and right marginals of `add_marginal()` draw
  with different seeds.

* Degenerate stats and transforms give one message per cause, and a value
  that overflows the scale transform says it "maps to infinity" instead of
  aborting on an invalid range.

* `after_stat()` in `tooltip`, `data_id`, `hover_group`, `hover_color` or
  `selected_color` is evaluated against the stat's output; box plots, violins,
  ridgelines and half-eyes say they do not support it yet.

* A plot too narrow for its panels leaves out its secondary y axis, y-axis
  title, y tick labels and side legends until the panels are 5 mm wide, with
  one warning; a plot too short also leaves out legends above or below.

* A composition laid out cell by cell that is too short leaves out its own
  caption, subtitle and title before its cells' rows.

* Tick labels thinned on a squeezed panel stay beside their panel, secondary
  axis labels thin like primary ones, and an axis with no label that fits
  gives up its label row with a warning.

* A collected composition legend taller than the room beside the cells wraps
  into more columns instead of running off the figure.

* A composition cell with `add_marginal()` wraps long x tick labels as the
  plot does on its own.

* In a `facet_wrap()` whose last row is not full, a column that ends early
  draws its x axis under its last panel.

* The warning for an inset, a plot drawn as a mark or a sparkline that left
  out rows names which box and how to make room.

* A `coord_fixed()` inset whose axes and titles outgrow its box shrinks the
  box to them and leaves out tick labels the panel cannot show.

* An inset, a plot drawn as a mark and a table's sparklines are laid out on
  their own box, leaving out (with a warning) what does not fit.

* `add_marginal()` draws in an aligned composition, with the marginal row and
  column as tracks of the shared grid.

* An independent composition that collects legends also collects a faceted
  cell's own collected legend and a single-panel cell's
  `guide_legend(position = "panel")` legend.

* An aligned composition cell draws `coord_trans()`, `theme_sketch()`,
  `set_mask()` / `clip_to()` and plots drawn as marks as a lone plot does,
  and centres a legend on its panel and top marginal.

* A composition with a top marginal and a secondary x axis in one row (or a
  right marginal and secondary y axis in one column) uses the cell-by-cell
  layout.

* `add_marginal()` curves and bars carry no keys, tooltips or other element
  metadata, and take their own hand-drawn seed under `theme_sketch()`.

* A secondary axis on a map (`coord_sf()` or an sf layer) is an error, as
  under `coord_flip()` and `coord_polar()`.

* Compiling a plot, composition or table restores the per-plot draw state
  afterwards.

* A plot compiled during another compile (from a `labels` function or custom
  stat) keeps its own state, provenance and warnings, and a plot drawn as a
  mark no longer inherits its host layer's state.

* `mark_histogram()`, `mark_freqpoly()`, `mark_bar()`'s count and
  `mark_density()` respect `weight`, as in ggplot2.

* Rows outside a histogram's explicit `breaks` join the "Removed n rows"
  warning and `spec_diagnose()`'s `stat` column.

* A stat's non-finite-rows warning joins its layer's one "Removed n rows"
  warning, summed over facet panels, and names the layer.

* An axis with no range to train is one unit wide in transform space, so an
  empty log or sqrt axis draws an empty panel instead of aborting.

* Lines, paths, steps and areas remove rows outside a discrete axis's
  `limits` as points and bars do, with the "Removed n rows" warning.

* Plotmath scale labels (from `scales::label_math()`, a labelling function
  returning expressions, or an `expression()` vector) are typeset as math.

* Binned class labels avoid scientific notation for round numbers and label
  explicit `breaks` exactly.

* A missing (`NA`) entry in `labels` is drawn blank, as in ggplot2.

* A composition nested in another is laid out on its cell's size, so its
  labels wrap and thin and its panels do not collapse.

* Wrapped x tick labels take at most half of the plot's height; beyond that
  they stay on one line and thin.

* A plot whose fixed rows leave its panels under 5 mm gives up optional rows
  (caption, subtitle, title, secondary x axis, x-axis title, x tick labels)
  with one warning; compositions and animations do the same.

* Aligned compositions draw their cells' secondary axes and titles, and give
  them up before the cells' x-axis titles when too short.

* A secondary x axis whose long end label wraps no longer shrinks the panels,
  and its label row is no longer sized for the primary axis's
  `guide_axis(angle =)`.

* `vsparkline()` keeps its axes blank under any full theme, such as
  `theme_bw()`; the theme still sets colours, grid and background.

* A nested composition that collects its legend, including a single-plot one
  such as an `inset()` over one plot, hands it to an enclosing collecting
  composition instead of drawing it twice, as patchwork does.

* `interaction_model()` errors when one selection name is declared with
  different types or options in different cells or insets, naming both;
  repeated identical declarations give one record.

* `spec_diagnose()` counts rows outside a position scale's limits that the
  scale keeps under `oob` rather than `limits`, matching the "Removed n rows"
  warning.

* Statistical layers (histogram, density, frequency polygon, ECDF, smooth,
  hex) give the "Removed n rows" warning for the rows `spec_diagnose()`
  counts, name their own constructor, and no longer leak "NaNs produced".

* Long x tick labels wrap only where neighbours actually overlap, keep a gap
  between wrapped labels, and wrap on secondary axes and in aligned
  composition cells; a cell laid out on its own uses its cell's size.

* Tick labels on a panel squeezed far too small for them thin by the overlap
  rule instead of piling up, also in aligned composition cells.

* The collected legend of a composition laid out cell by cell sits
  `panel.spacing` from the cells, as in the aligned layout.

* A composition's collected legend merges only identical guides (aesthetic,
  title, breaks, labels, palette, key glyph, and limits for continuous
  guides), as patchwork does; collecting two different legends no longer
  fails in the cell-by-cell layout.

* Wrapped x tick labels hang from the panel edge and no longer run into the
  axis title.

* A plain facet strip label wider than its strip wraps to the strip's width
  and the strip grows to fit, unless `strip.clip = "off"` or the strips would
  take more than a quarter of the plot's height.

* `plot_alt()` and the SVG description use a guide's own title when one is
  set.

* Rows a position transform cannot map, or that a censoring `oob` turns into
  a gap in a line, count in the "Removed n rows" warning, as
  `spec_diagnose()` counts them.

* `spec_to_json()` gives the same clear message for a rich or expression
  scale name, guide title or break label as it does for `labs()`.

* In HTML output, the chunk options `fig-width`, `fig-height`, `fig-asp` and
  `out-width` size a plot or composition that was not given a size, and
  `fig-width` caps its display width.

* A nested composition next to a figure title, caption or collected legend
  band drops its outer margin on that side, as plot cells do.

* A keyed line, path or polygon drawn from several rows lists its rows' keys
  in `row_keys` (and `row_joins`) and gets a series key of its own; update
  vellumwidget along with this.

* An axis no layer maps directly is titled by its mapped range (`xmin`,
  `ymin`), as in ggplot2, and an inconsistent ribbon is an error.

* `mark_line()`, `mark_path()` and `mark_step()` count a missing value in
  their "Removed n rows" warning, and a path's warning names `mark_path()`.

* A scale name or guide title given as a plotmath `expression()` or quoted
  call is typeset as math, as in `labs()`.

* The alt text and the SVG's `<title>`/`<desc>` read `tex()`, `plotmath()`
  and inline `md()` math as plain text with Unicode symbols instead of TeX
  source.

* A plot of reference rules alone, such as `mark_rule(x = col)`, draws over
  an empty cross axis instead of failing with "No layer maps y".

* A wrapped discrete x tick label hyphenates a word wider than its share of
  the panel across up to three lines instead of running into its neighbour.

* An area or ribbon leaves a gap at a missing value, as a line does; in a
  stack the groups above keep their place, and the rows count once in the
  "Removed n rows" warning.

* A composition that can't be aligned (faceted, polar, sf or fixed-aspect
  cells, a `design`, insets or nested compositions) draws its title,
  subtitle, caption and `tag_levels` tags and collects identical legends.

* An aligned composition's collected legend keys its swatches when a cell is
  interactive, so vellumwidget can highlight a series from it.

* Aligned compositions no longer stretch fixed-aspect plots (`coord_fixed()`,
  a theme `aspect.ratio`, `vvenn()`); such cells keep their aspect.

* `spec_diagnose()` counts points and text dropped for a missing or censored
  size, matching the "Removed n rows" warning, and a layer repeated in every
  panel counts each row once.

* `animate()` gives the "Removed n rows" warning once per layer, counting the
  whole animation including rows that are in no frame.

* The room reserved for end tick labels fits wrapped x labels instead of
  coming out up to a few millimetres too wide on either side.

* `vvenn()` wraps or shrinks long set names to keep them inside the plot box.

* `mark_rule(x = 0)` draws a vertical line: `x` or `y` on a rule is read as
  `xintercept` / `yintercept`, also from `from_spec()` and Vega-Lite rules.

* `animate()`'s hint to give marks a `data_id` fires for ungrouped layers
  whose row count changes, and no longer fires for groups present in only one
  state.

* `vchord()` scales its ring, ribbons and labels to the panel it is drawn in,
  shrinking the label font if needed.

* A wrapped tick label at the end of an axis reserves half its widest line
  beyond the end break, not half its wrap width.

* `guide_axis(minor.ticks = TRUE, cap = "both")` caps the axis line at the
  outermost tick, major or minor, as ggplot2 does.

* `labs()` typesets a plotmath expression (`labs(x = expression(alpha^2))`)
  as math, as in ggplot2; alt text reads it as plain text.

* vellumplot requires vellum 0.18.0 or later, the first release that writes
  PowerPoint.

* A selection declared on an `inset()` plot reaches the composition's
  interaction model under the inset's scope.

* A plot with a selection, filter, scale bind or `condition()` but no
  `data_id` or `tooltip` keys its legend swatches, so legend clicks work in
  vellumwidget.

* Rows outside a discrete position scale's `limits` are removed with the
  "Removed n rows" warning before the stat and before other scales train, and
  `spec_diagnose()` counts them under `limits`.

## Documentation

* `?facet_wrap` and `?guide_axis` explain that long strip and tick labels wrap
  to the width the plot is compiled at.

* `?vtable` no longer says a table can go into a composition.

* The default `"grey40"` edge colour of `mark_edges()` and
  `mark_edge_bundle()` is documented.

* The interactivity article explains inset key scopes and legend swatch keys.

* `?sec_axis` no longer mentions the removed `|` and `/` composition
  operators.

* The articles cover more of the package: font weights and `element_geom()`,
  histogram binning and newer statistical marks, free-form marks and missing
  values, newer guides and scales, and rich-label alt text.

* The animation article is brought up to date (faceting, mark matching,
  reveals, frame variables, pauses, posters and output formats).

* The facets and composition article covers composition tags, strip clipping
  and `inset(align_to =)`, and its examples render cleanly.

* Get started has a "Saving to PowerPoint" section, `?render_plot` lists
  `.pptx` with an example, and the README lists the newer features.

* `?mark_polygon` gives the default fill as derived from the theme's
  `element_geom()`.

# vellumplot 0.25.1

* A row whose `size` is missing is left out and counted in the layer's
  "Removed n rows" warning, as in ggplot2, instead of being drawn at a `NaN`
  size, which crashed R in PDF output. This covers points, point ranges,
  nodes, the text marks and point features of `mark_sf()`.

* A graph node with a missing size no longer hides every edge.

* A continuous size legend no longer shows an "NA" key; a discrete size scale
  keeps it when `na.value` gives those rows a size.

# vellumplot 0.25.0

## New features

* `theme(strip.clip =)` sets whether facet strip text is clipped to its strip
  (`"inherit"`, `"on"` or `"off"`, as in ggplot2).

## Minor improvements and fixes

* Facet strip text is clipped to its strip, as in ggplot2, instead of running
  into the next panel; use `labeller = label_wrap_gen()` to wrap long labels.

* End tick labels that hang past the panel get room when the plot margin
  cannot hold them, so `plot.margin = 0` no longer cuts them at the page
  edge. Spacers on opposite sides are solved together.

* Aligned compositions that fill the page give the cells on their edges the
  same room.

* A composition's auto-tags (`compose_annotation(tag_levels =)`) take a band
  above each row of cells and honour the `plot.tag` element's `angle`.

* Layout measures text in the font the theme draws it in (family, face,
  weight and `cex`), so a wider theme font no longer overflows the legend or
  runs into the axis title.

* Axis gutters measure the widest tick label in the axis font rather than the
  label with the most characters.

* The plot tag and a composition's title, subtitle and caption reserve their
  rotated extent when their element sets an `angle`.

* Chord, sankey, hierarchy, scale-bar, Venn, compass, graticule and
  significance-bracket labels and `vtable()` cells use the theme's base text
  family, face and weight.

* `vtable()` measures its header row in bold, so a bold header no longer runs
  past its column.

* `theme()` and `set_theme()` on a plot with no theme of its own apply the
  tweak to the default theme at draw time, so `options(vellumplot.brand)` set
  after building a plot takes effect. The deferred tweak survives `as_spec()`.

# vellumplot 0.24.0

## New features

* `theme_brand()` themes a plot from a brand.yml file (Quarto's
  `_brand.yml`): colours, palette and fonts, built on `theme_minimal()` or
  another `base =`. It reads the brand Quarto resolved for the document by
  default, and `fetch_fonts = TRUE` fetches or registers the brand's fonts.

* `element_text(weight =)` sets a numeric font weight (100 to 900, or a name
  such as `"semi-bold"`); a bold `face` draws at least 700. Needs vellum
  0.16.0.9001.

* `options(vellumplot.brand = TRUE)` (or a path) applies the brand to every
  plot that has no theme of its own; `options(vellumplot.brand.fetch_fonts =
  TRUE)` fetches missing brand fonts for it.

* A composition with no theme of its own takes its page background and title
  bands from its first themed sub-plot, or from the brand.

* `as_spec()` warns when a theme's custom default palette is dropped.

# vellumplot 0.23.1

* `scale_colour_manual()`, `scale_fill_manual()` and the other manual scales
  accept a list of rich labels in `labels =`.

# vellumplot 0.23.0

## New features

* Math labels work wherever a plot draws text: `tex()` and `plotmath()` are
  re-exported from vellum and `md()` takes inline math between `$` signs, in
  `labs()` titles, discrete legend `labels =` lists, `mark_text()`,
  `mark_label()` and `annotate()`.

* `mark_text()` and `mark_label()` gain `parse = TRUE` to read labels as
  plotmath, as in ggplot2.

* `label_parsed()` typesets facet strips from plotmath values.

## Minor improvements and fixes

* Rich labels in a discrete legend, a mixed list in `mark_text()`,
  `annotate("text", label = md(...))` and `mark_label()` draw correctly.

* Alt text, accessible names and legend tooltips use a rich label's text (an
  `md()` label's words, a `tex()` label's source).

# vellumplot 0.22.1

* Edges stop at the rim of a `mark_node_pie()` pie, as they do at a
  `mark_nodes()` marker, so arrowheads into pies show.

* The `inset()` examples and the composition article give their insets a
  larger box.

# vellumplot 0.22.0

## Breaking changes

* A bare name in a mark argument that is not a column and holds a single
  value is a setting, not a mapping: `ink <- "red"; mark_point(color = ink)`
  draws red. `I(x)` forces a setting and `.env$x` a mapping; see "Mappings and
  settings" in `?mark_point`.

* `inset()` honours `align_to`: the default `"panel"` places the inset within
  the base plot's panel area, so existing insets move and shrink; pass
  `align_to = "full"` for the old placement.

* `theme_void()` has no plot margin, as in ggplot2; add
  `theme(plot.margin = c(5.5, 5.5, 5.5, 5.5))` for the old look.

## New features

* `mark_node_pie()` wedge colours get a legend and follow the fill scale, and
  `size` can be mapped with a size legend.

* `inset()` gains `shadow =` for a soft drop shadow.

## Minor improvements and fixes

* A fixed-aspect plot placed with `inset()` or `vellum::scene_inset()` shrinks
  its box to the plot's shape instead of letterboxing inside it.

* `mark_node_text(repel = TRUE)` leader lines stop at the rim of the node
  glyph.

* `mark_node_pie()` draws a single-category node as a whole disc, without a
  seam.

* `spec_to_vegalite()` exports `zero: false` for scales whose data leaves zero
  out and exports a layer's `tooltip`; `spec_from_vegalite()` imports the
  `tooltip` channel.

* `guide_bivariate()` sizes its swatches so x-edge break labels do not
  overlap.

* A panel's scale metadata says which gridlines it draws, so a widget
  re-ticking the axes draws the same set.

* `mark_rule()` draws under `coord_polar()` and `coord_radial()` as circles
  and spokes.

* An aligned composition draws each sub-plot's own title, subtitle, caption
  and tag.

* An element set with `theme()` is drawn even when its parent is blank, as in
  ggplot2.

* `animate()` no longer suggests a `data_id` for ridgeline and violin layers.

* A secondary axis on a log scale gets log breaks.

# vellumplot 0.21.1

* Point legend keys are no smaller than `theme(legend.key.point.min =)`, a
  radius in mm that defaults to 1, so keys for tiny points stay readable.

# vellumplot 0.21.0

## Minor improvements and fixes

* Point legend keys take a point layer's constant `size`, colour and shape
  and default to the points' own colour, as in ggplot2.

* Line-type, line-width and alpha legend keys draw in their layer's colour
  rather than grey.

* ggplot2's point shapes draw as R draws them: 8 and 11 have their own
  glyphs, 7, 9, 10, 12, 13 and 14 draw both parts, 15-18 and 20 are unoutlined
  and smaller, and each code has R's size.

* Mapping `shape` to a variable of SVG paths warns and points to the literal
  string or `scale_shape_identity()`.

* `mark_crossbar(width =)` is in data units with a default of 90% of the band,
  and its middle line is drawn thicker, as in ggplot2.

* Narrow date axes keep short labels ("Jan Jul") and judge label fit by the
  widths of neighbouring labels.

# vellumplot 0.20.0

## Minor improvements and fixes

* `mark_bar(width =)` and `mark_errorbar(width =)` are in data units, as in
  ggplot2; error bars default to 90% of the band, and dodged bars and error
  bars share the width.

* Bars, tiles and error-bar caps train a continuous axis on their edges, so
  the outer ones are not clipped; `mark_tile(width =, height =)` is honoured.

* ggplot2's numeric point shapes draw as in ggplot2: 0-14 open, 15-20 solid
  and 21-25 filled with `fill` inside a `color` outline, in plots and legend
  keys. The variants are also available by name (`"circle open"`, ...).

* A constant numeric `shape` and numeric codes under `scale_shape_identity()`
  draw their marker instead of nothing.

* The discrete size and alpha scales gain `drop =`.

* Date-break fitting reads `guide_axis(angle =, n.dodge =)`, measures the
  panel as the layout does, and keeps at least the first and last break.

* `mark_edge_bundle()`'s legend key is a translucent line.

* A flow-map trunk's default tooltip names the destinations it carries.

# vellumplot 0.19.0

## New features

* `animate()` supports faceted plots with fixed scales; free scales are
  refused with a clear message.

* `animate()` gains `start_pause`, `end_pause` and `rewind`, with gganimate's
  semantics.

* `anim_frame()` saves one frame of an animation as PNG, SVG or PDF, drawn
  exactly as in the animation.

* Titles, subtitles, captions and `mark_text()` labels can use frame
  variables such as `"{round(frame_time)}"`, updated on every frame. See
  *Frame variables* in `?animate`.

* `transition_time()` accepts `Date` and `POSIXct` times.

* `anim_save()` writes `.apng`, and explains how to convert to video or WebP;
  `render_plot()` on an animation points to `anim_save()`.

* `animate()` tells you once when marks without a `data_id` are matched by row
  order within groups whose size changes.

## Minor improvements and fixes

* `animate()` tweens marks by data identity (`data_id`, else group), so
  reordered rows no longer blend and groups present in one state fade in or
  out.

* `animate()` warns once when adjacent states cannot tween mark for mark, and
  cuts halfway through such a transition.

* `transition_reveal()` reveals the data along `along` instead of wiping a
  clip across the panel, and no longer draws spikes for multi-series lines.

* Effect underlays (`glow()`, `outline()`, `shadow()`, `motion()`) tween with
  their mark.

* `transition_time()` keeps every keyframe's rows for large integer times.

* `animate(nframes =)` must be a positive whole number.

* Fractional `fps` is written exactly.

* `outline()`, `shadow()` and `glow(color =)` on a multi-series line draw one
  underlay per series.

* `nudge_x` and `nudge_y` follow the data axes under `coord_flip()` and on
  reversed axes, as in ggplot2.

* Bars, histograms, tiles and boxplots draw on reversed axes.

* Bars on a continuous x axis are no longer clipped at the ends.

* A constant `if_true` in `condition()` is a setting, not a mapping, so it
  adds no legend.

* Date and date-time axes thin their default breaks to fit, with
  `pretty()`-style labels ("2000", "Jan").

* Legends drop unused factor levels, as in ggplot2; discrete scales gain
  `drop = FALSE` to keep them.

## Documentation

* The animation example and the `animate()`, `ease_aes()` and `anim_save()`
  examples show visible motion, and `animate()` documents when states cut.

# vellumplot 0.18.1

* A line, path or step with a colour constant within each series draws each
  series as one path instead of one segment per vertex pair.

* Two composition cells that condition the same aesthetic on the same
  selection keep their own `if_false` in vellumwidget.

* A per-row `if_false` of a `color` or `fill` condition is passed to the host
  as colours.

# vellumplot 0.18.0

## New features

* An interactive `mark_flow_map()` keys its branches, so flows get hover,
  tooltips and selection in vellumwidget.

## Minor improvements and fixes

* Requires vellum (>= 0.13.0).

* Two layers that condition the same aesthetic on the same selection keep
  their own `if_false` in vellumwidget.

* Legend keys take the layer's constant alpha, as in ggplot2, for filled,
  point and line marks; `mark_smooth()` keys stay opaque.

* A `mark_flow_map()` in a graph faceted by a vertex attribute draws only each
  panel's own edges.

# vellumplot 0.17.1

* Requires vellum (>= 0.12.0).

* Faceting and style grouping are faster on large data.

* Interactive marks carry their element meta as columns, so large keyed plots
  build faster.

# vellumplot 0.17.0

## Breaking changes

* Unmapped `mark_area()`, `mark_ribbon()`, `mark_density()`, `mark_tile()` and
  `mark_raster()` fill with ggplot2's area default (`"grey20"` on a light
  theme) instead of `"grey50"`.

* `mark_density()` draws its fill at `alpha = 0.8` by default.

* `position = "jitterdodge"` jitters as ggplot2's `position_jitterdodge()`
  does, with no vertical jitter by default.

## Minor improvements and fixes

* More built-in colours follow a dark theme's ink, paper and accent: NA keys,
  sparklines, hierarchies, chord labels, pie borders, leader lines and
  `outline()`. Their colour arguments default to `NULL`.

* `mark_hex()` without count fill and `vwaffle()` cells stay visible on
  `theme_dark()`, and colourbar frames follow the theme.

* A composition's collected legend honours the theme's `legend.position`, as
  in patchwork.

* Per-panel facet legends above or below the panels are collected into one
  when they would squeeze the panels.

* `position_dodge(preserve = "single")` sizes bars from the whole layer
  across facets, as ggplot2 does.

* A graph faceted by a vertex attribute draws only each panel's own edges,
  keys nodes and edges per panel, and caps edges at their own nodes.

# vellumplot 0.16.0

## Breaking changes

* `position = "dodge"` splits the width at each x among the groups present
  there, with a default dodge width of the bar width, as ggplot2 does; points
  dodge too. `position_dodge(preserve = "single")` keeps every element one
  group wide.

* A discrete `alpha`, `size` or `linewidth` mapping groups a layer, as in
  ggplot2.

* Default element keys always name the panel, layer and row
  (`"p1-1:l2:7"`), so default-keyed layers no longer share keys. Give layers
  the same `data_id` to link them on purpose.

## New features

* Themes set the default colours of unmapped marks through
  `theme(geom = element_geom(ink, paper, accent))`, as ggplot2 does, so
  `theme_cyberpunk()` no longer draws black points on its dark panel.

## Minor improvements and fixes

* Each sub-plot of an aligned composition places its legends where its guide
  or `legend.position` asks; collected legends gather from every side.

* Per-panel facet legends are collected into the plot's legend, with a
  message, when they would squeeze the panels.

# vellumplot 0.15.1

* `annotate()` layers are no longer keyed just because the plot declares a
  selection, which kept vellumwidget's zoomed canvas working.

* Compiling a big plot is faster.

# vellumplot 0.15.0

## Breaking changes

* Legends of a scale resolved `"independent"` across facets are drawn beside
  each panel; a guide `position` collects them as before.

* A layer is grouped by the interaction of all its discrete `color`, `fill`,
  `pattern`, `linetype` and `shape` mappings, as in ggplot2.

* `scale_*_binned()` bins like ggplot2 by default (`style = "extended"`);
  quantile binning is `style = "quantile"`. `scale_*_steps()` is ggplot2's
  two-colour binned scale.

* `scale_size_manual()` and `scale_alpha_manual()` on a numeric variable
  error, as in ggplot2.

* `color` and `fill` are separate scales with their own legends, as in
  ggplot2; the legends merge when they show the same title and keys.

* `mark_contour_filled()` and `mark_density_2d_filled()` draw ggplot2's
  lowest band, so the whole grid is painted.

## New features

* Guides gain `position =` (`"right"`, `"left"`, `"top"`, `"bottom"`,
  `"inside"`), as in ggplot2 3.5, so one plot can carry legends on several
  sides.

* The guide position `"panel"` draws a legend beside each facet panel.

* `guide_bins()` draws a binned scale's legend as ggplot2 does.

* `scale_*_stepsn()` gains `values =`.

* The date, datetime, time and binned position scales take `guide =`.

* vellumwidget enacts `bind_scale()`, so brushing an overview zooms the bound
  views.

* `select_interval()` gains `bind = "scales"` for linked zoom.

* Composition cells' panels get unique names and the scale metadata a host
  needs to zoom them.

* `spec_to_vegalite()` exports free facet scales and `resolve_scale()`, and
  `spec_from_vegalite()` reads a facet's `resolve.scale`.

## Minor improvements and fixes

* Default element keys no longer coincide with user `data_id`s.

* Element keys no longer collide between faceted cells of a composition.

* An aligned composition keeps the theme's `plot.margin` around the figure.

* ggplot2 plots no longer break when vellumplot is attached after ggplot2.

* A merged legend of a filled mark draws its constant outline or fill.

* `scale_fill_identity()` declares a fill scale.

* `guide_axis(check.overlap = TRUE)` also thins free facet, fixed-aspect and
  marginal axes.

* Horizontal error bars, line ranges and point ranges dodge along y, as in
  ggplot2.

# vellumplot 0.14.1

* `add_marginal(group = TRUE)` fills each group's histogram or density in its
  colour again.

# vellumplot 0.14.0

## Breaking changes

* A discrete colour scale honours character `limits`, and its `labels` may be
  a function or a vector named by level.

* Rows censored by a position scale's `oob` are counted in the "Removed n
  rows" warning and removed before the stat, as in ggplot2.

* On filled marks a `color` given with a `fill` outlines the shapes instead of
  overriding the fill, as in ggplot2.

## New features

* More ggplot2 scale constructors with ggplot2's argument names: manual shape,
  line-type, size and alpha scales, `scale_*_hue()`, `_grey()`, `_ordinal()`,
  the binned `_steps2()`, `_stepsn()`, `_fermenter()`, `_viridis_b()`, size
  and alpha variants, and `scale_x_log10()`, `_sqrt()`, `_reverse()`.

* `guide_axis()` staggers (`n.dodge`), rotates (`angle`) and thins
  (`check.overlap`) axis labels and adds minor ticks and `cap`;
  `guide_axis_logticks()` draws log10 ticks.

* `mark_density_2d()` and `mark_density_2d_filled()` draw 2-D density
  contours and `mark_quantile()` quantile regression lines, as in ggplot2.

* `mark_rect()`, `mark_polygon()`, `mark_path()`, `mark_curve()` and
  `mark_spoke()` match ggplot2's geoms.

* `mark_errorbar()`, `mark_linerange()`, `mark_pointrange()`,
  `mark_halfeye()` and `mark_interval()` gain `orientation` for horizontal
  intervals.

* Continuous colour scales gain `limits`, `oob` and `na.value`.

* `resolve_scale()` accepts non-position scales, giving each facet panel its
  own scale and legend.

## Minor improvements and fixes

* Wrapped x tick labels reserve the height of the label with the most lines.

* Each sub-plot of a composition honours its own inside or `"none"` legend
  position.

* Filled contour bands no longer flood the panel, and groups too small for a
  2-D density are skipped.

* A literal `xend`, `yend`, `xmin`, `xmax`, `ymin` or `ymax` is a coordinate
  again.

* `as_spec()` serializes declarative facet labellers.

# vellumplot 0.13.0

## Breaking changes

* A discrete colour scale (`scale_*_manual()`, `scale_*_discrete()`,
  `scale_*_brewer()`, ...) on a numeric variable errors, as in ggplot2,
  instead of giving every distinct number its own colour.

* Discrete position axes drop unused factor levels, as ggplot2 does;
  `scale_x_discrete(drop = FALSE)` keeps them.

* `x = Inf` / `-Inf` (and `y`) on a continuous axis sits on the panel edge,
  as in ggplot2, instead of being lost.

* A factor, character or logical mapped to `size` or `alpha` trains a
  discrete scale, as in ggplot2: levels spread over the range, the legend
  shows the levels and merges with a matching colour or shape legend (#220).

* `guide_coloursteps()` labels each bin boundary in its own precision, so
  breaks spanning orders of magnitude are no longer padded to the smallest.

* The `single_level_scale` and `legend_overflow` lint rules also check
  discrete shape, linetype and pattern scales, and
  `guide_legend(reverse = TRUE)` reverses a pattern legend.

* A discrete `pattern`, `linetype` or `shape` groups a layer when no `group`,
  `color` or `fill` does, so stacks, stats and dodges follow it; a
  pattern-only stack runs in legend order.

* A violin or ridgeline `fill` (or other aesthetic) that varies within a
  shape is dropped with a warning, as in ggplot2, instead of painting the
  first row's value.

* A stat layer with too few points or no finite values warns and draws
  nothing, grouped or not; before, an ungrouped layer aborted the plot.

* `mark_count()`'s `after_stat(prop)` is the share of the point's group, as
  in ggplot2's `stat_sum()`, not of the whole layer.

* `mark_density()` evaluates over the layer's data range, as ggplot2 does,
  so the axis is no longer padded by kernel tails; new `trim = TRUE` ends
  each group's curve at its own data.

* `mark_violin()` trims each violin to its data by default, as
  `geom_violin()` does; `trim = FALSE` gives the untrimmed outline.

* `mark_hull(expand =)` and `mark_node_hull(expand =)` grow hulls by a
  uniform rounded margin instead of scaling about the centroid;
  `mark_node_hull()` defaults to `expand = 0.04`.

* `mark_histogram()`'s default `bins = 30` places bins as ggplot2 does, with
  the outer bins centred on the extremes, so counts match
  `geom_histogram()`.

## New features

* `mark_histogram()` gains `binwidth`, `breaks`, `boundary`, `center` and
  `closed` with ggplot2's meaning, computes `ncount` and `ndensity`, and
  widens the x axis to the outer bar edges.

* New `mark_freqpoly()` draws bin counts as a frequency polygon, one line
  per group, with `mark_histogram()`'s binning arguments.

* `mark_summary()` draws point ranges with `fun.data` (`"mean_se"`,
  `"mean_cl_normal"`, `"mean_sdl"`, `"median_hilow"` or a function) or
  `fun.min` / `fun.max`, plus `fun.args`, like `stat_summary()`.

* `mark_boxplot()` and `mark_violin()` gain `orientation`, inferred as in
  ggplot2, so a discrete `y` with a continuous `x` draws horizontally.

* `facet_wrap()` and `facet_grid()` take a `labeller` (`label_value()`,
  `label_both()`, `label_wrap_gen()`, `as_labeller()`, a named vector or a
  function); several facet variables give one strip line each.

* `guide_bivariate()` labels the swatch edges with the class breaks
  (`labels = FALSE` turns them off) and `rotate = TRUE` turns the grid into
  a diamond.

* `scale_x_discrete()` and `scale_y_discrete()` gain `breaks`, `labels` and
  `drop`.

* Continuous position, colour, `scale_size()` and `scale_alpha()` scales
  gain `oob` (`"censor"`, `"squish"`, `"keep"` or a function such as
  `scales::oob_squish_any()`); the defaults are unchanged.

* Legends can sit inside the panels with
  `theme(legend.position = "inside", legend.position.inside = c(x, y))` or
  `legend.position = c(x, y)`, with `legend.justification`.

* `coord_cartesian(xlim =, ylim =)` and the other coords' limits zoom a
  discrete axis in level positions, as in ggplot2.

* `spec_diagnose()`'s report gains a `stat` column for rows a stat leaves
  out and an `oob` column for rows outside `limits` but still drawn; limits
  follow each scale's `oob`. The pre-compile check for a manual or discrete
  palette on a continuous colour variable is now an error (#208).

* Stat parameters (`bins`, `binwidth`, `adjust`, `span`, `level`, `height`,
  `segments`, `n`) are validated by the mark constructors, with an error
  naming the argument.

## Minor improvements and fixes

* Violins on `scale_y_binned()` estimate their density from the continuous
  values, so the outline is no longer lumpy and cut off.

* An all-missing aesthetic, or a continuous scale with no data and no
  limits, draws no legend.

* A two-vertex graph on the default stress layout no longer warns about data
  length.

* Faceted interactive plots without a `data_id` key elements as
  `"<panel>:<row>"`, so hovering one panel no longer lights up unrelated
  marks in others.

* `md()`, `vl_pattern()`, `sketch()`, `linear_gradient()` and
  `radial_gradient()` are re-exported from vellum, so attaching both
  packages reports no conflicts.

# vellumplot 0.12.0

## New features

* `select_interval()` brushes a data range on `encodings` `"x"`, `"y"` or
  both, tested by data value so continuous, transformed, date and discrete
  axes and facets all work; `on =` remains as an alias.

* `bi_class()`, `bi_pal()`, `scale_fill_bivariate()`,
  `scale_color_bivariate()` and `guide_bivariate()` draw bivariate
  choropleths with a 2-D legend, on `mark_sf()` and ordinary marks.

* A mapped `linewidth` on `mark_line()` and `mark_step()` tapers smoothly
  along each series as one stroke, instead of one segment per span (#165).

* `spec_diagnose()` takes a `PlotSpec`, reports rows that will not be shown
  per layer and reason, checks facet variables, mixed `color`/`fill` kinds
  and discrete palettes on continuous data, and prints a summary.

## Minor improvements and fixes

* Default date and datetime breaks span the trained range including
  `limits`, and an all-`NA` date column draws an axis with no ticks.

* Theme text sizes cascade from `text`; new `rel()` gives relative sizes and
  every complete theme takes `base_size` and `base_family`.

* A layer's own data is faceted on the facet variables it has, and facet
  levels are the union over the plot and layer data, as in ggplot2.

* `mark_rule()` draws each rule in its own mapped `color`, `alpha` or
  `linetype`.

* `mark_text(repel = TRUE)` and `mark_label(repel = TRUE)` no longer crash
  when a row has a missing position or label.

* Missing values follow ggplot2: a missing category gets a trailing `"NA"`
  level, a missing facet value its own `"NA"` panel, and rows missing a
  continuous position are removed with one warning per layer.

* A plot drawn inside another (`annotate("sparkline")`,
  `annotate("grob")`) no longer resets the outer plot's selection keys,
  `filter_by()` tags and page size.

* `position_stack()` and `position_fill()` stack like ggplot2: negative and
  positive heights separately, every row at an x, and grouped areas on the
  union of their x values; the first group level now sits on top.

* Legends merge only when they share the title and the same keys and labels,
  and any pair of keyed legends can merge.

* `plot_provenance()` records scale-refs for every trained scale, including
  `alpha`, `linetype`, `linewidth`, `pattern` and graph edge channels.

* Alt text names the drawn axes under `coord_flip()` and follows `labs()`
  aliases for legends.

# vellumplot 0.11.1

## Minor improvements and fixes

* Violins, ridgelines and half-eyes estimate their density on the
  transformed values, so they draw cleanly on log and sqrt axes.

* An axis widened for density tails re-picks its breaks over the widened
  range; breaks you set are kept.

* `tooltip`, `data_id`, `hover_group`, `hover_color` and `selected_color`
  follow stats that reorder or summarise rows; a summarising stat keeps a
  value only if it is constant within each group or the layer.

* Provenance maps each element of a row-preserving stat (dot plot, outlier
  label, window, count) to its own source rows.

* The colour bar title no longer overlaps the top tick label, and labels on
  a horizontal bar no longer collide.

* A continuous `fill`, `color` or `alpha` varying along an area or ribbon
  series errors, as in ggplot2, instead of shattering the band.

* `scale_*_brewer()` and `scale_*_distiller()` draw the real ColorBrewer
  palettes, sized to the levels, and take `type` and `direction`.

# vellumplot 0.11.0

## Breaking changes

* On box plots, violins and ridgelines `color` strokes the outline and
  `fill` fills, as in ggplot2; the outline defaults to `"grey20"`.

## New features

* Every mark honours the `group` aesthetic, under one grouping rule for
  stats, positions and connected marks; `spec_to_vegalite()` exports it as
  `detail`.

* `position_stack(vjust =)` and `position_fill(vjust =)` place labels within
  their stacked span.

## Minor improvements and fixes

* Violins, ridgelines and half-eyes fit their axis on transformed scales and
  free facet scales.

* The colour scale trains on `fill` values from every layer, even when
  another layer maps `color`, and errors when layers disagree on its kind.

* Dodge and stack apply to every mark that can use them, so error bars,
  ranges, cross-bars, text and labels follow dodged or stacked bars.

* Box plots, violins and slab-intervals split each category by group, side
  by side.

* Stats that reorder or summarise rows keep aesthetics aligned; hex, 2-D
  bins and 2-D densities compute per group, and an aesthetic varying within
  a group is dropped with a warning.

* A mark given a `position` it does not support errors, naming the
  positions it supports.

* A line or step mapped to a continuous colour stays connected, colouring
  each segment, and a continuous colour no longer groups a stat.

# vellumplot 0.10.0

## Breaking changes

* `guides(linewidth =)` and `lims(linewidth =)` address the new line-width
  scale; use `guides(edge_width =)` and `lims(edge_width =)` for graph
  edges.

* `plot_lint()`'s optional arguments must be named, since they follow `...`.

## New features

* `linewidth` is mappable on `mark_line()`, `mark_step()` and
  `mark_segment()`, with a new `scale_linewidth()` and its own legend.

* `mark_flow_map()` branches taper smoothly as one ribbon each.

* `guide_colourbar(n.breaks =)` sets roughly how many ticks a colour bar
  carries.

* `guide_colourbar()` gains `barwidth`, `barheight`, `ticks`,
  `ticks.colour` and `label.position`; `guide_colorbar()` is an alias.

* New `guide_coloursteps()` (alias `guide_colorsteps()`) draws a binned
  colour scale as a segmented bar.

* `guide_legend(nested = TRUE)` draws a size legend as nested bubbles.

* `guide_legend()` gains `override.aes`.

* `ease_aes()` takes `position`, `color`, `size` and `alpha` to ease each
  aesthetic on its own curve.

* New `mark_sf_label()` labels `sf` features at their interior point.

* `scale_x_continuous()` and `scale_y_continuous()` gain `expand`.

* `theme_sketch()` sketches the plot's current theme instead of resetting
  it.

* New `mark_outlier_label()` labels only the outliers.

* New `mark_series_label()` labels each colour series at its line end.

* New `mark_signif()` draws significance brackets with p-values or stars.

* New `scale_color_steps()` and `scale_fill_steps()` aliases of the binned
  colour scales.

* Knitting to HTML emits inline SVG; other targets keep the device render.

* New `plot_data_uri()` encodes a plot as a `data:` URI (SVG or PNG).

* New `theme_light()`, `theme_dark()` and `theme_linedraw()`.

* New `scale_*_viridis_c()`, `scale_*_viridis_d()`, `scale_*_brewer()`,
  `scale_*_distiller()` and `scale_*_gradientn()`.

* `scale_color_continuous()` and `scale_fill_continuous()` gain `limits`.

* The graph layout registry gains `gem`, `graphopt`, `dh` and `lgl`.

* New `vwaffle()` draws waffle charts.

* New `position_sina()` (`position = "sina"`).

* New `mark_raincloud()` combines a half-eye cloud with sina rain.

* New `mark_abline()`, `mark_function()`, `mark_pointrange()`,
  `mark_crossbar()` and `mark_count()`.

* `plot_lint()` passes every `vellum::vl_lint()` argument (`exclude`, `cvd`,
  `rules`, `min_text_pt`), returns finding boxes (`x0`, `y0`, `x1`, `y1`),
  and its grammar rules are in the engine's rule registry (#147).

## Minor improvements and fixes

* Requires vellum >= 0.6.8.

* Tagged PDFs tag marks as artifacts, so screen readers no longer announce
  internal ids (#145).

* `spec_from_json()` reads back a spec with a coord, and integer stat
  parameters survive a spec round trip.

* Provenance row keys index the whole table under facets and for layer
  data, and `provenance_payload()` gains a `sources` block.

* `inset()`, `repeat_()`, `vgraph()` on an empty graph and chord diagrams
  with negative flows report clear errors.

* `mark_raster()` errors on categorical or irregular grids, pointing to
  `mark_tile()`.

* `as_spec()` refuses plots with interactivity or animation instead of
  dropping them.

* Ordered factors and POSIXct time zones survive a spec round trip.

* `spec_to_vegalite()` and `spec_from_vegalite()` drop and report
  unsupported features instead of crashing, including two aesthetics on one
  channel.

* `mark_text(label = "...")` with a constant label draws, and a text mark
  without `label` errors.

* `mark_series_label()` errors clearly on a discrete x.

* `mark_sf_label()` skips empty geometries.

* `guide_legend(override.aes =)` survives legend merging.

* `guide_colourbar()` and `guide_coloursteps()` fix reversed labels,
  horizontal overflow, `barwidth` on horizontal bars and NA swatches.

* An empty facet cell no longer crashes a mark with an `after_stat()`
  channel, or any aggregating mark in `facet_grid()`.

* `mcp_serve()` handles more than one request per process.

* `from_spec()` and `vplot_from_spec()` honour supplied `data`.

* `transition_states()` filters a layer's own data per keyframe.

* Non-looping `transition_reveal()` and `transition_time()` reach their
  final keyframe.

* `labs(x = NULL)` blanks the axis title.

* Many arguments are validated earlier with clearer errors.

* A discrete axis no longer draws minor gridlines.

* A guide without a title reserves no title band.

* An `NA` facet value drops the row consistently.

* Stacked bars and areas drop an `NA` height instead of breaking the stack.

* A non-finite break draws no gridline, tick or label.

* Serializing a preset theme with `element_*()` overrides warns.

* `clip_to()` rejects a vertex with an `NA` group.

* `alpha`, `linewidth` and mapped `size` are honoured on marks that ignored
  them.

* One-sided limits such as `ylim(0, NA)` train the open end from the data.

* Numbers on a discrete axis sort numerically.

* A factor and a character layer on one discrete axis combine correctly.

* `mark_pie()` and `mark_donut()` accept a constant `x`.

* `mark_edge_bundle()` and `mark_flow_map()` accept `effects =`.

* `layout = "dendrogram"` on a disconnected graph errors clearly.

* `vtable()` draws a blank cell for a short or empty sparkline.

* Faceting on a non-syntactic column name round-trips through `as_spec()`.

* A variable colouring both nodes and edges draws one legend (#94).

* Animated SVGs keep their clips across frames (vellum >= 0.6.7).

* `mark_contour_filled()` closes bands along the grid boundary.

* `mark_scalebar()` labels read left to right in every corner.

* `mark_sf()` keeps a constant `fill` and `color` apart.

# vellumplot 0.9.0

## Breaking changes

* `glow()` and `shadow()` draw with a real Gaussian blur instead of stacked
  copies; `glow()`'s `layers` and `blend` no longer stack copies.

* The `seed` argument of `mark_text(repel = TRUE)` and
  `mark_label(repel = TRUE)` is inert: the repel solver is deterministic.

* `isoband` is no longer needed: `mark_contour()` and
  `mark_contour_filled()` trace contours with `vellum::vl_contour()`.

## New features

* `mark_sf(merge = TRUE)` dissolves adjacent features that share a fill into
  one region, removing internal borders; it is ignored on interactive layers.

* `axis.text.x` and `axis.text.y` honour `angle`, and long horizontal discrete
  tick labels wrap onto several lines instead of colliding.

* `pdf_pages()` writes several plots, or one plot per facet cell, into one
  multi-page PDF; `render_all()` renders a list of plots in parallel.

* `mark_text()` and `mark_label()` gain `effects =` and accept `glow()` and
  `shadow()`.

* `element_text(cex = )` sets a size multiplier that cascades through the
  theme, and axis tick labels use tabular figures.

* `vvenn()` draws 2- or 3-set Venn diagrams whose regions are solid geometry,
  filled and labelled by their counts.

* A point `shape` can be an SVG icon (a path `d` string or a `.svg` file),
  constant or mapped through `scale_shape(values = )`.

* `render_plot(cvd = )` renders a PNG through a colour-vision-deficiency
  simulation.

* `plot_lint()` flags legibility problems: small text, low contrast,
  off-canvas or overlapping labels, single-level encodings, long legends.

* `pattern_hatch()` adds a vector hatch fill, usable as a constant `fill` or a
  `scale_pattern()` value.

* Tagged PDFs mark gridlines, ticks and backgrounds as artifacts, so screen
  readers skip them.

* `plot_manifest()` fingerprints the resolved fonts, and `plot_verify()`
  reports a font mismatch (`fonts_ok`) apart from a data mismatch (`data_ok`).

* `mark_text(repel = TRUE)` and `mark_label(repel = TRUE)` work on faceted,
  polar and `coord_trans()` plots, solved per panel.

* `mark_text_path()` sets one label per group along its path, each glyph
  following the tangent.

* Long plot titles, subtitles and captions wrap to the page width.

* `mark_line()`, `mark_step()`, `mark_area()`, `mark_ribbon()`, `mark_text()`
  and the sf polygon marks can be keyed with `data_id` for interactivity.

* `as_spec()`, `from_spec()`, `spec_to_json()`, `spec_from_json()` and
  `spec_schema()` serialize a plot as a portable document, refusing what a
  document cannot carry with a `vellumplot_unserializable` error.

* `spec_fields()`, `vplot_from_spec()`, `spec_diagnose()`, `mcp_serve()` and
  `vplot_ask()` support generating validated plot specs from LLMs and agents.

* `spec_to_vegalite()` and `spec_from_vegalite()` translate a documented
  subset of plots to and from Vega-Lite, reporting what they cannot map.

* `inspect_source()` asks a host to surface the data rows behind a clicked or
  hovered element.

* `provenance_join()`, `provenance_payload()`, `plot_manifest()`,
  `plot_svg(manifest = TRUE)` and `plot_verify()` tie drawn elements to their
  data and let a figure be checked against it.

* `coord_sf(graticule = TRUE)` draws reprojected meridians and parallels;
  `mark_scalebar()` and `mark_compass()` add a scale bar and a north arrow.

* `transition_states()`, `transition_time()`, `transition_reveal()`,
  `animate()`, `ease_aes()` and `anim_save()` add keyframe animation, saved as
  GIF, animated PNG or animated SVG.

## Minor improvements and fixes

* `mark_label()`'s background box is keyed as its hit target, and the interval
  bars of `mark_interval()` and `mark_halfeye()` carry the datum key.

# vellumplot 0.8.0

## Breaking changes

* `mark_text()`, `mark_label()` and `mark_node_text()` lose the unused
  `max_overlaps` argument.

## New features

* `mark_flow_map()` draws a one-to-many flow map on a `vgraph()` plot, with
  branch widths tracking flow volume.

* `mark_edge_bundle()` draws a graph's edges as bundled curves.

* `vchord()` and `mark_chord()` draw directed chord diagrams.

* `vgraph()` accepts `hclust` and `dendrogram` objects and gains
  `"dendrogram"` and `"unrooted"` layouts; `vdendrogram()` is a preset.

* `mark_edges(routing = "elbow")` gains `elbow_at` and `elbow_axis`.

* `vhierarchy()` respects `scale_fill_*()` and gains `lighten`; mapping `fill`
  colours every node by that variable.

## Minor improvements and fixes

* Degenerate inputs no longer break the layout: a single value under
  `coord_fixed()`, a polar-centred map, collinear circle-pack leaves.

* A very deep hierarchy or dendrogram aborts with a clear message.

* `mark_line(window = )` requires a positive integer `k`.

* `condition()` carries a negative or computed constant `if_false` into the
  interaction model.

* A genuine error in a faceted layer whose data lacks the facet variable is no
  longer swallowed.

* `mark_point(auto = TRUE)` no longer datashades under `coord_polar()` or
  `coord_trans()`.

* `vsankey()` and `mark_sankey()` abort when a column's nodes cannot fit,
  pointing at `node_gap`.

* Summarising bars drop categories whose summary is `NA` with a warning, and
  keep `color` and `fill` aligned.

* Position, size, alpha and edge scales reject malformed `limits` or `range`
  with a clear message; `scale_size_area()` validates `max_size`.

* `add_marginal()` rejects a factor mapping.

* `select_point()`, `select_interval()`, `vgraph()` and `area()` validate
  their arguments.

* `mark_text()` honours `hjust` and `vjust` passed as variables.

* `mark_node_text(label = )` overrides the default vertex name.

# vellumplot 0.7.0

## Breaking changes

* `vhierarchy()` draws sunbursts, icicles, treemaps and circle packs from one
  parent list, and replaces `vsunburst()` and `mark_sunburst()`.

## New features

* `select_point()`, `select_interval()`, `condition()`, `filter_by()`,
  `bind_scale()`, `add_selection()` and `interaction_model()` declare
  interactivity in the plot spec; they are inert on a static render.

* `select_point(group_by = )` links whole groups on hover and click.

## Minor improvements and fixes

* Sunbursts, polar pies and graph self-loops are no longer mirrored, and
  sunbursts wind clockwise from twelve o'clock.

# vellumplot 0.6.0

## Breaking changes

* The hole fraction is `inner_radius` everywhere (`mark_donut()` was `hole`),
  and `mark_ridgeline()`'s overlap control is `height` (was `scale`).

## New features

* `vsankey()` and `mark_sankey()` draw sankey diagrams from a flow list.

* `vsankey()` gains `show_values`, `flow_color`, `node_width` and `node_gap`,
  and orders nodes to minimise ribbon crossings.

* `vsunburst()` and `mark_sunburst()` draw radial hierarchies.

* `mark_halfeye()` and `mark_interval()` draw ggdist-style slab and interval
  marks.

* `coord_radial()` adds partial arcs (`end`) and donut holes
  (`inner_radius`).

* `scale_size_area()` maps a value to marker area.

* `position_nudge()`, `position_jitter()`, `position_dodge()`,
  `position_dodge2()` and `position_jitterdodge()` take parameters.

* `mark_text(repel = TRUE)` and `mark_label(repel = TRUE)` move overlapping
  labels apart with leader lines (single cartesian panel only).

* `mark_line(window = )` applies rolling, cumulative, offset and rank
  transforms per group.

* `scale_color_gradient2()` and `scale_fill_gradient2()` add diverging colour
  scales.

* `trans = "symlog"` adds a symmetric-log position axis.

* `mark_ellipse()` and `mark_hull()` enclose groups of points.

* `mark_smooth()` fits `"loess"`, `"glm"`, `"gam"` and `"rq"`, with new
  `formula`, `span` and `method.args`; `method = "auto"` follows ggplot2.

* `mark_ecdf()`, `mark_contour()`, `mark_contour_filled()`, `mark_dotplot()`,
  `mark_qq()` and `mark_qq_line()` accept `sketch =`; `mark_pie()` and
  `mark_donut()` accept `blend =`.

* Cartesian panels are pannable and gridlines are tagged, so interactive hosts
  can pan and zoom.

* Continuous colour scales attach `filter_value` and a `colorbar` descriptor
  for interactive value-range filters.

* Panels carry a `scales` descriptor so hosts can map pixels to data values.

## Minor improvements and fixes

* `vsunburst()` colours wedges by top-level branch and winds clockwise from
  twelve o'clock.

* `vsankey()` reserves margin so node labels stay on the panel.

* `vsunburst()` rejects missing or negative leaf values; `mark_halfeye()` and
  `mark_interval()` skip thin categories with a warning and reject `width =`.

# vellumplot 0.5.0

## New features

* Continuous position scales gain `sec.axis`, with `sec_axis()` and
  `dup_axis()`.

* `mark_line()`, `mark_step()`, `mark_segment()` and `mark_edges()` gain
  `auto = TRUE` to datashade large inputs.

* `mark_datashade(spread = )` spreads single-pixel marks.

* Continuous and binned colour scales interpolate in Oklab by default;
  `options(vellumplot.color.interpolation = "srgb")` restores the old ramps.

* `mark_errorbar()` and `mark_linerange()` take interactivity keys.

* `scale_shape()` adds `"triangle_down"` and `"star"`.

## Minor improvements and fixes

* Rich `md()` legend titles are measured, so they no longer clip.

# vellumplot 0.4.0

## New features

* `mark_datashade()` shades categorically by a mapped discrete colour, with a
  legend, and gains `span` and `clip`.

* `mark_image()` draws images at data points (#33).

* `coord_trans()` warps the display of position axes.

* `add_marginal()` draws marginal densities or histograms.

* `mark_area()` gains `position` and stacks by default.

* `theme()` styles a composition's figure-level title bands, legend and tags.

## Minor improvements and fixes

* `mark_violin()` and `mark_ridgeline()` no longer clip at the panel edges.

* Constant positional values (`y = 0`) train the scales, and `xend` and `yend`
  extend the axis range.

* `mark_sf()` compiles large non-interactive maps much faster.

* `mark_segment()`, `mark_linerange()`, `mark_rule()`, `mark_errorbar()`,
  `mark_rug()`, `mark_edges()` and `mark_contour()` honour `linetype` (#30).

* `annotate("rect", ...)` honours infinite bounds (#29).

* Continuous labels no longer group thousands by default (#27).

* Invalid `design` areas, per-row interactivity values, theme settings,
  `vplot()` sizes and short shape, linetype or binned palettes error clearly.

* `facet_grid()` alt text names the row and column variables.

* Gradient fills on marks that do not support them error clearly.

* Horizontal colour bars draw the `NA` key, `guide_legend(reverse = TRUE)`
  flips colour bars, and minor gridlines follow uneven breaks.

* Numeric facet variables order numerically.

* Bars and areas on log or square-root axes draw from the axis floor, and
  reversed limits stay reversed.

* Grouped `after_stat(density)` and `after_stat(prop)` normalise per group.

* `coord_trans()` rejects `"reverse"` and bars on nonlinear axes; bin stats
  abort cleanly on all-`NA` input; duplicated raster cells error.

* Composition auto-tags continue past 26 plots (`AA`, `AB`, ...).

* `mark_label()` honours mapped `fill`, several density marks honour `alpha`,
  and `mark_rug()` honours mapped `color`.

* `hover_colour` and `selected_colour` are recognised, and a British `colour =`
  stops the default count fill of `mark_bin2d()` and `mark_hex()`.

* `vgraph()` warns when a vertex or edge attribute clashes with a layout
  column.

# vellumplot 0.3.0

## New features

* `mark_contour()` and `mark_contour_filled()` draw 2-D density contours or
  contour a supplied `z` surface.

* `scale_x_binned()` and `scale_y_binned()` bin a continuous axis.

* `mark_text()` draws rich `md()` labels and multi-line labels.

* `plot_alt()` and `labs(alt = )` give every plot alt text, carried into SVG
  and tagged PDF output.

* `colour =` works as an alias for `color`, and `scale_colour_*()` aliases
  are added.

## Minor improvements and fixes

* Uses vellum's renamed `vl_*()` graphics primitives.

* Mapped `size` and `shape` show an "NA" key, and `NA` shapes no longer error.

* Generated alt text honours scale names, the count axis and graphs.

# vellumplot 0.2.1

* Requires vellum 0.1.1 or later, for its compound `native + mm` unit.

* `mark_text()` and `mark_label()` gain `nudge_x` and `nudge_y`, in
  millimetres.

* `shadow()`'s `x` and `y` offsets are in millimetres, with new defaults.

# vellumplot 0.2.0

## New features

* `scale_x_date()`, `scale_x_datetime()`, `scale_x_time()` and their `y`
  twins add date and time axes.

* `scale_alpha()` and `scale_linetype()` add mapped opacity and line types.

* `scale_*_identity()` scales use data values as they are.

* `xlim()`, `ylim()` and `lims()` set limits.

* `guides()` and `guide_legend(reverse = , title = )` control legends.

* `mark_ecdf()`, `mark_rug()`, `mark_qq()` and `mark_qq_line()` add
  distribution marks.

* `mark_violin()`, `mark_ridgeline()` and `mark_dotplot()` add density-shape
  marks.

# vellumplot 0.1.1

* `plot_provenance()` returns the compiled scene's provenance table.

* Provenance rows are refined per element for line, area, ribbon, step, text
  and boxplot marks.

# vellumplot 0.1.0

* Initial release: a declarative, pipe-first grammar of graphics compiled to a
  `vellum` scene.

* `vplot()` starts a plot; printing it draws to the active device and
  `render_plot()` writes a file, with `dpi` control.

* Marks: points, lines, rules, bars, areas, ribbons, steps, intervals,
  segments, box plots, tiles, rasters, 2-D bins, hexes, text, labels, pies.

* Stats: histograms, smooths, densities and summaries, with `after_stat()`.

* Continuous, log, discrete, colour and size scales, axes, and legends that
  stack, merge and match the mark's glyph.

* `facet_wrap()` and `facet_grid()` with free or shared scales.

* Stack, dodge, fill and jitter positions.

* `mark_datashade()` and `mark_point(auto = TRUE)` for large point clouds.

* Cartesian, flipped, fixed and polar coordinate systems.

* `theme_gray()`, `theme_minimal()`, `theme_bw()`, `theme_classic()`,
  `theme_void()`, `theme_cyberpunk()`, `theme_sketch()` and `theme()`.

* Effects (`glow()`, `outline()`, `shadow()`), gradient fills, `sketch()`
  rendering and `blend =` modes.

* `hconcat()`, `vconcat()`, `concat()`, `wrap_plots()`, `inset()`,
  `compose_annotation()` and `repeat_()` compose plots.

* `mark_sf()` and `coord_sf()` draw maps; binned colour scales for
  choropleths.

* `vgraph()`, `mark_edges()`, `mark_nodes()`, `mark_node_text()` and
  `scale_edge_width()` draw networks.

* Interactivity declarations (`data_id`, `tooltip`, `hover_group`,
  `hover_color`, `selected_color`) and keyed legends, inert on static renders.

* Every mark carries a stable id and provenance back to its data rows.
