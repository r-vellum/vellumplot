# Changelog

## vellumplot (development version)

## vellumplot 0.31.0

### Breaking changes

- [`guide_legend()`](https://r-vellum.github.io/vellumplot/reference/guides.md)
  on a binned or continuous colour scale draws one key per break, as in
  ggplot2 ([\#738](https://github.com/r-vellum/vellumplot/issues/738)).
  For one key per class, use
  [`guide_bins()`](https://r-vellum.github.io/vellumplot/reference/guide_bins.md);
  drop
  [`guide_legend()`](https://r-vellum.github.io/vellumplot/reference/guides.md)
  to get the stepped bar or colour bar back.

- Binned scales take one label per break, as in ggplot2, and a labels
  function gets the breaks
  ([\#720](https://github.com/r-vellum/vellumplot/issues/720)). Pass one
  label per break where you passed one per class.

- An explicit NA factor level, or NA inside discrete `limits`, keeps its
  place, label and `na.value` colour, as in ggplot2
  ([\#719](https://github.com/r-vellum/vellumplot/issues/719)).

### Features

- [`print()`](https://rdrr.io/r/base/print.html) lays a default-size
  plot out at the size of the device it draws in, and again when
  RStudio’s or Positron’s Plots pane is resized, so labels wrap for the
  new size ([\#718](https://github.com/r-vellum/vellumplot/issues/718)).

- [`spec_to_vegalite()`](https://r-vellum.github.io/vellumplot/reference/spec_to_vegalite.md)
  frames the plot title as `theme(plot.title.position)` aligns it
  ([\#735](https://github.com/r-vellum/vellumplot/issues/735)).

### Performance

- A small plot compiles about a third faster than in 0.30.0: the default
  theme is built once and resolved themes are reused
  ([\#726](https://github.com/r-vellum/vellumplot/issues/726)), axes and
  panel viewports are built without re-checking arguments
  ([\#737](https://github.com/r-vellum/vellumplot/issues/737)), and
  vellum 0.23.0 measures text faster. Compositions build each of their
  plots once per compile instead of once per layout pass
  ([\#725](https://github.com/r-vellum/vellumplot/issues/725)).

### Bug fixes

#### Layout and titles

- A long title over a
  [`coord_fixed()`](https://r-vellum.github.io/vellumplot/reference/coord_cartesian.md)
  or
  [`coord_polar()`](https://r-vellum.github.io/vellumplot/reference/coord_polar.md)
  panel wraps inside the page instead of running off it
  ([\#736](https://github.com/r-vellum/vellumplot/issues/736)).

- Text fitted to an aspect-locked panel measures the panel in its
  aspect, not as a square
  ([\#729](https://github.com/r-vellum/vellumplot/issues/729)).

- [`annotate()`](https://r-vellum.github.io/vellumplot/reference/annotate.md)
  as the first layer no longer titles the axes with its constants
  ([\#728](https://github.com/r-vellum/vellumplot/issues/728)).

- Date breaks in a composition cell, inset or table sparkline are fitted
  to the box the plot is drawn in
  ([\#723](https://github.com/r-vellum/vellumplot/issues/723)).

#### Guides and alt text

- [`guide_colourbar()`](https://r-vellum.github.io/vellumplot/reference/guides.md)
  and
  [`guide_coloursteps()`](https://r-vellum.github.io/vellumplot/reference/guides.md)
  draw no NA key, as in ggplot2
  ([\#724](https://github.com/r-vellum/vellumplot/issues/724)).

- [`plot_alt()`](https://r-vellum.github.io/vellumplot/reference/plot_alt.md)
  describes a
  [`mark_dotplot()`](https://r-vellum.github.io/vellumplot/reference/mark_violin.md)
  drawn with other layers by its bins and stacks when it is the main
  layer ([\#721](https://github.com/r-vellum/vellumplot/issues/721)).

#### Vega-Lite

- [`spec_to_vegalite()`](https://r-vellum.github.io/vellumplot/reference/spec_to_vegalite.md)
  exports a layer’s own data as that layer’s inline data
  ([\#730](https://github.com/r-vellum/vellumplot/issues/730)), and
  [`spec_to_vegalite()`](https://r-vellum.github.io/vellumplot/reference/spec_to_vegalite.md)
  and
  [`spec_from_vegalite()`](https://r-vellum.github.io/vellumplot/reference/spec_to_vegalite.md)
  handle views whose layers have their own data or sorts as Vega-Lite
  draws them
  ([\#734](https://github.com/r-vellum/vellumplot/issues/734)).

- [`spec_from_vegalite()`](https://r-vellum.github.io/vellumplot/reference/spec_to_vegalite.md)
  reads a line with a step interpolation as
  [`mark_step()`](https://r-vellum.github.io/vellumplot/reference/mark_area.md)
  ([\#731](https://github.com/r-vellum/vellumplot/issues/731)), reads a
  datum on any mark’s channel as a constant
  ([\#732](https://github.com/r-vellum/vellumplot/issues/732)), and
  orders a discrete axis and its missing values as Vega-Lite sorts them
  ([\#733](https://github.com/r-vellum/vellumplot/issues/733)).

### Dependencies

- vellumplot requires vellum 0.23.0
  ([\#739](https://github.com/r-vellum/vellumplot/issues/739)).

## vellumplot 0.30.0

This release brings more defaults in line with ggplot2. Plots may look
different from 0.29.0: check the breaking changes below. vellumplot now
requires vellum 0.22.0
([\#717](https://github.com/r-vellum/vellumplot/issues/717)).

### Breaking changes

- Breaking change: the plot title, subtitle and caption align with the
  panels by default, as in ggplot2, and
  `theme(plot.title.position = "plot")` aligns them with the whole plot
  ([\#706](https://github.com/r-vellum/vellumplot/issues/706)).

- Breaking change: binned colour and fill scales draw a stepped colour
  bar by default, as ggplot2’s
  [`guide_coloursteps()`](https://r-vellum.github.io/vellumplot/reference/guides.md).
  Use `guides(fill = guide_legend())` for one swatch per class
  ([\#707](https://github.com/r-vellum/vellumplot/issues/707)).

- Breaking change: the viridis scales draw viridisLite’s colours and
  every viridisLite `option`, as ggplot2
  ([\#676](https://github.com/r-vellum/vellumplot/issues/676)).

- Breaking change: an ordered factor mapped to `color` or `fill` gets
  the viridis palette by default, as in ggplot2
  ([\#668](https://github.com/r-vellum/vellumplot/issues/668)).

- Breaking change:
  [`mark_dotplot()`](https://r-vellum.github.io/vellumplot/reference/mark_violin.md)
  bins by dot density and draws dots one bin wide that touch, on a 0-1
  count axis, as `geom_dotplot()`
  ([\#701](https://github.com/r-vellum/vellumplot/issues/701)).

- Breaking change:
  [`mark_contour_filled()`](https://r-vellum.github.io/vellumplot/reference/mark_contour.md)
  and
  [`mark_density_2d_filled()`](https://r-vellum.github.io/vellumplot/reference/mark_density_2d.md)
  bands get ggplot2’s ordered interval levels and a discrete legend
  ([\#666](https://github.com/r-vellum/vellumplot/issues/666)).

- Breaking change:
  [`mark_label()`](https://r-vellum.github.io/vellumplot/reference/mark_text.md)
  boxes are as tall and as padded as `geom_label()` boxes
  ([\#665](https://github.com/r-vellum/vellumplot/issues/665)).

- Breaking change:
  [`position_nudge()`](https://r-vellum.github.io/vellumplot/reference/position.md)
  shifts in the axis’s transformed units, as in ggplot2
  ([\#646](https://github.com/r-vellum/vellumplot/issues/646)).

- Breaking change: `coord_radial(direction = )` reverses the angle for
  any given direction, as in ggplot2 4
  ([\#644](https://github.com/r-vellum/vellumplot/issues/644)).

- Breaking change:
  [`spec_from_vegalite()`](https://r-vellum.github.io/vellumplot/reference/spec_to_vegalite.md)
  reverses the levels of a discrete y that has no `reverse`, so it draws
  them top down as Vega-Lite does. This includes JSON exported by
  vellumplot 0.29.0 or earlier
  ([\#694](https://github.com/r-vellum/vellumplot/issues/694)).

### Features

- [`position_nudge()`](https://r-vellum.github.io/vellumplot/reference/position.md)
  takes one shift per row of the data, as ggplot2, and
  [`mark_text()`](https://r-vellum.github.io/vellumplot/reference/mark_text.md)
  and
  [`mark_label()`](https://r-vellum.github.io/vellumplot/reference/mark_text.md)
  take a nudge per row, also in facets
  ([\#683](https://github.com/r-vellum/vellumplot/issues/683),
  [\#667](https://github.com/r-vellum/vellumplot/issues/667)).

- [`compose_annotation()`](https://r-vellum.github.io/vellumplot/reference/compose_annotation.md)
  takes `alt`, the alt text of a composition
  ([\#698](https://github.com/r-vellum/vellumplot/issues/698)).

### Bug fixes

#### Text and labels

- [`mark_text()`](https://r-vellum.github.io/vellumplot/reference/mark_text.md)
  places each label by its own `hjust` and `vjust`, resolves “inward”
  and “outward” by position, and lines up and spaces multi-line labels
  as ggplot2 does
  ([\#693](https://github.com/r-vellum/vellumplot/issues/693),
  [\#681](https://github.com/r-vellum/vellumplot/issues/681),
  [\#680](https://github.com/r-vellum/vellumplot/issues/680)).

- [`mark_text()`](https://r-vellum.github.io/vellumplot/reference/mark_text.md)
  and
  [`mark_label()`](https://r-vellum.github.io/vellumplot/reference/mark_text.md)
  draw a `family` or `fontface` column per label, and leave out a label
  of size 0 instead of failing
  ([\#672](https://github.com/r-vellum/vellumplot/issues/672),
  [\#691](https://github.com/r-vellum/vellumplot/issues/691)).

- [`mark_label()`](https://r-vellum.github.io/vellumplot/reference/mark_text.md)
  draws its text in `family` and `fontface` and places the box with
  `hjust` and `vjust`, as `geom_label()` does
  ([\#658](https://github.com/r-vellum/vellumplot/issues/658)).

- [`mark_label()`](https://r-vellum.github.io/vellumplot/reference/mark_text.md)
  legend keys are sized like the label boxes, in the layer’s font, and
  key a mapped `size`, `linewidth` or `linetype` with boxed letters, as
  `draw_key_label()` does
  ([\#682](https://github.com/r-vellum/vellumplot/issues/682),
  [\#664](https://github.com/r-vellum/vellumplot/issues/664)).

- An [`md()`](https://r-vellum.github.io/vellumplot/reference/vl_md.md)
  title, subtitle or caption draws inline math with spaces once, not
  once per word
  ([\#687](https://github.com/r-vellum/vellumplot/issues/687)).

- A plot knitted more than once to an HTML page gets its own SVG title,
  description and clip ids each time
  ([\#703](https://github.com/r-vellum/vellumplot/issues/703)).

#### Marks, stats and positions

- `mark_step(direction = "mid")` steps halfway between `x` values, as
  `geom_step()`, and an unknown direction is an error
  ([\#686](https://github.com/r-vellum/vellumplot/issues/686)).

- [`mark_boxplot()`](https://r-vellum.github.io/vellumplot/reference/mark_boxplot.md)
  draws its boxes `width` wide instead of ignoring `width`, as ggplot2
  ([\#677](https://github.com/r-vellum/vellumplot/issues/677)).

- [`mark_signif()`](https://r-vellum.github.io/vellumplot/reference/mark_signif.md)
  shows a p-value with as many digits as keep it on its side of each
  star threshold, labels one below machine precision `p < 2.22e-16`, and
  widens the y-axis to hold its top bracket’s label
  ([\#700](https://github.com/r-vellum/vellumplot/issues/700),
  [\#684](https://github.com/r-vellum/vellumplot/issues/684),
  [\#678](https://github.com/r-vellum/vellumplot/issues/678)).

- [`position_nudge()`](https://r-vellum.github.io/vellumplot/reference/position.md)
  moves box plots, violins, intervals, ridgelines and significance
  brackets along a discrete axis, as ggplot2
  ([\#660](https://github.com/r-vellum/vellumplot/issues/660)).

- [`position_dodge()`](https://r-vellum.github.io/vellumplot/reference/position.md)
  draws a bar whose group is missing rightmost at its x, and
  [`position_stack()`](https://r-vellum.github.io/vellumplot/reference/position.md)
  and
  [`position_fill()`](https://r-vellum.github.io/vellumplot/reference/position.md)
  put a missing group at the bottom of the stack, as ggplot2
  ([\#669](https://github.com/r-vellum/vellumplot/issues/669),
  [\#651](https://github.com/r-vellum/vellumplot/issues/651)).

- [`mark_smooth()`](https://r-vellum.github.io/vellumplot/reference/mark_histogram.md)
  and other stats that drop their layer in one facet panel name that
  panel in the warning
  ([\#647](https://github.com/r-vellum/vellumplot/issues/647)).

#### Scales, axes and layout

- [`scale_colour_continuous()`](https://r-vellum.github.io/vellumplot/reference/scale_color_continuous.md),
  [`scale_colour_gradient()`](https://r-vellum.github.io/vellumplot/reference/scale_color_continuous.md)
  and the other continuous colour scales read a lone string given first
  as the legend title, as ggplot2, and refuse a colour typo
  ([\#659](https://github.com/r-vellum/vellumplot/issues/659),
  [\#679](https://github.com/r-vellum/vellumplot/issues/679)).

- A numeric intercept on a date or date-time axis keeps its date breaks
  and the data’s time zone
  ([\#670](https://github.com/r-vellum/vellumplot/issues/670)).

- A `date_breaks` interval far finer than the range is thinned before
  its breaks are built, and warns once for each axis drawn
  ([\#663](https://github.com/r-vellum/vellumplot/issues/663)).

- `theme(strip.placement = )` places the right strips of
  [`facet_grid()`](https://r-vellum.github.io/vellumplot/reference/facet_wrap.md)
  around a secondary y axis, and each plot of a composition row keeps
  its own placement, as ggplot2
  ([\#653](https://github.com/r-vellum/vellumplot/issues/653)).

- End tick labels of an independently laid-out composition overhang into
  its title and caption bands, as in an aligned one
  ([\#662](https://github.com/r-vellum/vellumplot/issues/662)).

#### Specs, provenance and Vega-Lite

- [`plot_verify()`](https://r-vellum.github.io/vellumplot/reference/plot_verify.md)
  verifies a plot with per-row nudges against its data, and
  [`plot_manifest()`](https://r-vellum.github.io/vellumplot/reference/plot_manifest.md)
  lists only the plot’s own columns
  ([\#711](https://github.com/r-vellum/vellumplot/issues/711),
  [\#689](https://github.com/r-vellum/vellumplot/issues/689)).

- [`mark_label()`](https://r-vellum.github.io/vellumplot/reference/mark_text.md)
  text links only to the rows of the labels it draws in
  [`plot_provenance()`](https://r-vellum.github.io/vellumplot/reference/plot_provenance.md)
  ([\#708](https://github.com/r-vellum/vellumplot/issues/708)).

- [`plot_alt()`](https://r-vellum.github.io/vellumplot/reference/plot_alt.md)
  describes a
  [`mark_dotplot()`](https://r-vellum.github.io/vellumplot/reference/mark_violin.md)
  as a dot plot with its bins and tallest stack
  ([\#709](https://github.com/r-vellum/vellumplot/issues/709)).

- [`spec_from_json()`](https://r-vellum.github.io/vellumplot/reference/spec_to_json.md)
  and
  [`spec_from_vegalite()`](https://r-vellum.github.io/vellumplot/reference/spec_to_vegalite.md)
  refuse an untrusted setting of the wrong type, value or range, naming
  its field
  ([\#649](https://github.com/r-vellum/vellumplot/issues/649)), and
  [`from_spec()`](https://r-vellum.github.io/vellumplot/reference/as_spec.md)
  warns when its `data` lacks the column of a per-row nudge
  ([\#690](https://github.com/r-vellum/vellumplot/issues/690)).

- [`spec_to_vegalite()`](https://r-vellum.github.io/vellumplot/reference/spec_to_vegalite.md)
  exports more of a plot: nudges (as `dx`/`dy` on text marks),
  [`mark_step()`](https://r-vellum.github.io/vellumplot/reference/mark_area.md)
  directions, bars and areas in position, rule intercepts (missing,
  dates, date-times, variables, rule-only plots), box plot outlines and
  outliers, histogram bins as Vega bins them, quarterly date labels and
  integer constants
  ([\#712](https://github.com/r-vellum/vellumplot/issues/712),
  [\#688](https://github.com/r-vellum/vellumplot/issues/688),
  [\#710](https://github.com/r-vellum/vellumplot/issues/710),
  [\#648](https://github.com/r-vellum/vellumplot/issues/648),
  [\#675](https://github.com/r-vellum/vellumplot/issues/675),
  [\#654](https://github.com/r-vellum/vellumplot/issues/654),
  [\#674](https://github.com/r-vellum/vellumplot/issues/674),
  [\#685](https://github.com/r-vellum/vellumplot/issues/685),
  [\#655](https://github.com/r-vellum/vellumplot/issues/655),
  [\#692](https://github.com/r-vellum/vellumplot/issues/692),
  [\#656](https://github.com/r-vellum/vellumplot/issues/656),
  [\#650](https://github.com/r-vellum/vellumplot/issues/650),
  [\#671](https://github.com/r-vellum/vellumplot/issues/671)).

- [`spec_to_vegalite()`](https://r-vellum.github.io/vellumplot/reference/spec_to_vegalite.md)
  reports what it cannot draw: a jittered position, box plot outliers
  that Vega-Lite fills in another colour, and nudges it cannot export
  ([\#713](https://github.com/r-vellum/vellumplot/issues/713),
  [\#688](https://github.com/r-vellum/vellumplot/issues/688)).

- [`spec_from_vegalite()`](https://r-vellum.github.io/vellumplot/reference/spec_to_vegalite.md)
  imports a layer’s own inline data, reports view transforms it does not
  apply, orders a discrete y by a null or one-value `sort` and over
  every layer on y, draws each bin of a binned colour scale in
  Vega-Lite’s colour and reads a null value as `NA`
  ([\#714](https://github.com/r-vellum/vellumplot/issues/714),
  [\#715](https://github.com/r-vellum/vellumplot/issues/715),
  [\#673](https://github.com/r-vellum/vellumplot/issues/673),
  [\#671](https://github.com/r-vellum/vellumplot/issues/671)).

#### Other

- [`render_all()`](https://r-vellum.github.io/vellumplot/reference/documents.md)
  words its errors about `paths` for plots, not scenes
  ([\#697](https://github.com/r-vellum/vellumplot/issues/697)).

### Performance

- [`mark_label()`](https://r-vellum.github.io/vellumplot/reference/mark_text.md)
  draws turned labels about 15 times faster, their boxes in one grob
  ([\#695](https://github.com/r-vellum/vellumplot/issues/695)).

- An axis with a thousand tick labels draws about ten times faster
  ([\#661](https://github.com/r-vellum/vellumplot/issues/661)).

### Documentation

- [`?render_all`](https://r-vellum.github.io/vellumplot/reference/documents.md)
  says that on macOS plots render in turn unless `workers` is given
  ([\#704](https://github.com/r-vellum/vellumplot/issues/704)).

- The “Differences from ggplot2” article explains that
  [`mark_text()`](https://r-vellum.github.io/vellumplot/reference/mark_text.md)
  and
  [`mark_label()`](https://r-vellum.github.io/vellumplot/reference/mark_text.md)
  sizes are in points and default to 8, and that
  [`mark_signif()`](https://r-vellum.github.io/vellumplot/reference/mark_signif.md)
  shows more digits near a star threshold than ggsignif
  ([\#652](https://github.com/r-vellum/vellumplot/issues/652),
  [\#702](https://github.com/r-vellum/vellumplot/issues/702)).

- The Vega-Lite section of “Specs and agents” explains how date-times in
  a named time zone export
  ([\#657](https://github.com/r-vellum/vellumplot/issues/657)).

## vellumplot 0.29.0

This release brings many defaults closer to ggplot2. Plots may look
different from 0.28.0: check the breaking changes below.

### Breaking changes

#### Scales and axes

- Breaking change: numeric, date and time axes compute their breaks over
  the padded range and draw breaks in the padding, as ggplot2
  ([\#564](https://github.com/r-vellum/vellumplot/issues/564),
  [\#605](https://github.com/r-vellum/vellumplot/issues/605)).

- Breaking change: axis ticks point out of the panel and take the room
  ggplot2 gives them
  ([\#523](https://github.com/r-vellum/vellumplot/issues/523)).

- Breaking change:
  [`scale_size()`](https://r-vellum.github.io/vellumplot/reference/scale_size.md)
  maps values to the marker’s area over ggplot2’s default range
  ([\#526](https://github.com/r-vellum/vellumplot/issues/526)).

- Breaking change: `scale_*_manual()` pairs unnamed `values` with
  explicit `breaks` in order, as ggplot2 does
  ([\#499](https://github.com/r-vellum/vellumplot/issues/499)).

- Breaking change:
  [`scale_x_continuous()`](https://r-vellum.github.io/vellumplot/reference/scale_x_continuous.md)
  and
  [`scale_y_continuous()`](https://r-vellum.github.io/vellumplot/reference/scale_x_continuous.md)
  refuse `limits` that are not numbers and accept a function of the
  trained range;
  [`scale_x_date()`](https://r-vellum.github.io/vellumplot/reference/scale_x_date.md),
  [`scale_x_datetime()`](https://r-vellum.github.io/vellumplot/reference/scale_x_date.md)
  and
  [`scale_x_time()`](https://r-vellum.github.io/vellumplot/reference/scale_x_date.md)
  refuse limits that are not two values of the scale’s class
  ([\#555](https://github.com/r-vellum/vellumplot/issues/555),
  [\#561](https://github.com/r-vellum/vellumplot/issues/561)).

- Breaking change:
  [`scale_x_reverse()`](https://r-vellum.github.io/vellumplot/reference/scale_x_continuous.md)
  and other transformed continuous scales refuse dates and date-times,
  as ggplot2
  ([\#566](https://github.com/r-vellum/vellumplot/issues/566)).

- Breaking change:
  [`dup_axis()`](https://r-vellum.github.io/vellumplot/reference/sec_axis.md)
  repeats the primary axis title by default, as ggplot2’s
  [`derive()`](https://r-vellum.github.io/vellumplot/reference/derive.md),
  and
  [`sec_axis()`](https://r-vellum.github.io/vellumplot/reference/sec_axis.md)
  aborts when its transformation is undefined over part of the axis
  range ([\#520](https://github.com/r-vellum/vellumplot/issues/520),
  [\#599](https://github.com/r-vellum/vellumplot/issues/599)).

#### Mappings and marks

- Breaking change: a mapping whose length is neither 1 nor the number of
  rows aborts instead of being recycled, and mappings such as
  [`mean()`](https://rdrr.io/r/base/mean.html) or
  [`cut()`](https://rdrr.io/r/base/cut.html) are evaluated on the whole
  layer data, not per facet panel or animation state, as in ggplot2
  ([\#506](https://github.com/r-vellum/vellumplot/issues/506),
  [\#509](https://github.com/r-vellum/vellumplot/issues/509)).

- Breaking change: a missing `shape` draws no point, with a blank legend
  key, as in ggplot2
  ([\#503](https://github.com/r-vellum/vellumplot/issues/503)).

- Breaking change: a `color` outlines the bands of
  [`mark_contour_filled()`](https://r-vellum.github.io/vellumplot/reference/mark_contour.md)
  and the cells of
  [`mark_hex()`](https://r-vellum.github.io/vellumplot/reference/mark_tile.md)
  and
  [`mark_bin2d()`](https://r-vellum.github.io/vellumplot/reference/mark_tile.md)
  instead of replacing their fill
  ([\#597](https://github.com/r-vellum/vellumplot/issues/597)).

- Breaking change:
  [`mark_violin()`](https://r-vellum.github.io/vellumplot/reference/mark_violin.md)
  sizes its violins by area by default, as ggplot2, with a new `scale`
  argument ([\#484](https://github.com/r-vellum/vellumplot/issues/484)).

- Breaking change:
  [`mark_density()`](https://r-vellum.github.io/vellumplot/reference/mark_tile.md)
  titles its density axis “density” and refuses both `x` and `y`, as
  ggplot2 ([\#562](https://github.com/r-vellum/vellumplot/issues/562)).

- Breaking change:
  [`mark_label()`](https://r-vellum.github.io/vellumplot/reference/mark_text.md)
  draws ggplot2 4.0’s box border, with `border_color`, `label_padding`
  and `label_r` to change it, and its legend keys draw a boxed letter,
  as `draw_key_label()` does
  ([\#604](https://github.com/r-vellum/vellumplot/issues/604),
  [\#611](https://github.com/r-vellum/vellumplot/issues/611)).

#### Coords, facets and layout

- Breaking change: bars along the radius of
  [`coord_polar()`](https://r-vellum.github.io/vellumplot/reference/coord_polar.md)
  and
  [`coord_radial()`](https://r-vellum.github.io/vellumplot/reference/coord_polar.md)
  take 90% of their band, as in ggplot2
  ([\#521](https://github.com/r-vellum/vellumplot/issues/521)).

- Breaking change:
  [`coord_radial()`](https://r-vellum.github.io/vellumplot/reference/coord_polar.md)
  takes `reverse` as ggplot2 4, and its deprecated `direction = -1`
  reverses the angle as there
  ([\#624](https://github.com/r-vellum/vellumplot/issues/624)).

- Breaking change:
  [`facet_grid()`](https://r-vellum.github.io/vellumplot/reference/facet_wrap.md)
  takes `rows` and `cols` as ggplot2 does, and both facet functions take
  [`vars()`](https://r-vellum.github.io/vellumplot/reference/vars.md)
  and column names, including non-syntactic ones
  ([\#528](https://github.com/r-vellum/vellumplot/issues/528)).

- Breaking change:
  [`facet_wrap()`](https://r-vellum.github.io/vellumplot/reference/facet_wrap.md)
  drops the columns no panel reaches, and errors when `ncol * nrow`
  holds fewer cells than panels, as ggplot2
  ([\#588](https://github.com/r-vellum/vellumplot/issues/588),
  [\#613](https://github.com/r-vellum/vellumplot/issues/613)).

- Breaking change:
  [`concat()`](https://r-vellum.github.io/vellumplot/reference/concat.md)
  and
  [`wrap_plots()`](https://r-vellum.github.io/vellumplot/reference/concat.md)
  lay out plots in patchwork’s default grid
  ([\#589](https://github.com/r-vellum/vellumplot/issues/589)).

#### Specs

- Breaking change:
  [`spec_from_json()`](https://r-vellum.github.io/vellumplot/reference/spec_to_json.md),
  [`from_spec()`](https://r-vellum.github.io/vellumplot/reference/as_spec.md)
  and the MCP server refuse R code outside an allowlist unless
  `trusted = TRUE`
  ([\#495](https://github.com/r-vellum/vellumplot/issues/495)).

- Breaking change:
  [`spec_from_vegalite()`](https://r-vellum.github.io/vellumplot/reference/spec_to_vegalite.md)
  reads date-times on a local scale, and DateTime objects without
  `utc: true`, in local time
  ([\#540](https://github.com/r-vellum/vellumplot/issues/540)).

### Features

- [`coord_cartesian()`](https://r-vellum.github.io/vellumplot/reference/coord_cartesian.md),
  [`coord_flip()`](https://r-vellum.github.io/vellumplot/reference/coord_cartesian.md),
  [`coord_fixed()`](https://r-vellum.github.io/vellumplot/reference/coord_cartesian.md),
  [`coord_trans()`](https://r-vellum.github.io/vellumplot/reference/coord_trans.md),
  [`coord_sf()`](https://r-vellum.github.io/vellumplot/reference/coord_sf.md)
  and
  [`coord_radial()`](https://r-vellum.github.io/vellumplot/reference/coord_polar.md)
  take `expand`, as ggplot2
  ([\#500](https://github.com/r-vellum/vellumplot/issues/500),
  [\#593](https://github.com/r-vellum/vellumplot/issues/593),
  [\#612](https://github.com/r-vellum/vellumplot/issues/612)).

- Secondary axes take their own guide from `guides(x.sec = , y.sec = )`
  and `sec_axis(guide = )`;
  [`scale_x_discrete()`](https://r-vellum.github.io/vellumplot/reference/scale_x_continuous.md)
  and the date and time scales take `sec.axis`;
  [`as_spec()`](https://r-vellum.github.io/vellumplot/reference/as_spec.md)
  and
  [`spec_to_json()`](https://r-vellum.github.io/vellumplot/reference/spec_to_json.md)
  write secondary axes
  ([\#548](https://github.com/r-vellum/vellumplot/issues/548),
  [\#600](https://github.com/r-vellum/vellumplot/issues/600),
  [\#603](https://github.com/r-vellum/vellumplot/issues/603)).

- [`scale_x_continuous()`](https://r-vellum.github.io/vellumplot/reference/scale_x_continuous.md),
  [`scale_x_date()`](https://r-vellum.github.io/vellumplot/reference/scale_x_date.md)
  and the other continuous and date position scales read a lone string
  given first as the axis title, as ggplot2
  ([\#635](https://github.com/r-vellum/vellumplot/issues/635)).

- [`scale_x_date()`](https://r-vellum.github.io/vellumplot/reference/scale_x_date.md),
  [`scale_x_datetime()`](https://r-vellum.github.io/vellumplot/reference/scale_x_date.md)
  and
  [`scale_x_time()`](https://r-vellum.github.io/vellumplot/reference/scale_x_date.md)
  take `date_minor_breaks`
  ([\#565](https://github.com/r-vellum/vellumplot/issues/565)).

- [`scale_colour_date()`](https://r-vellum.github.io/vellumplot/reference/scale_colour_date.md)
  and its siblings set date breaks, labels and limits on colour, fill,
  size and alpha
  ([\#485](https://github.com/r-vellum/vellumplot/issues/485)).

- [`theme()`](https://r-vellum.github.io/vellumplot/reference/theme_gray.md)
  sets tick lengths per axis side and styles minor ticks with
  `axis.minor.ticks.*` elements, as in ggplot2
  ([\#492](https://github.com/r-vellum/vellumplot/issues/492)).

- [`mark_density()`](https://r-vellum.github.io/vellumplot/reference/mark_tile.md)
  draws a horizontal density when only `y` is mapped or with
  `orientation = "y"`, and computes `count`, `scaled`, `ndensity`,
  `wdensity` and `n` for
  [`after_stat()`](https://r-vellum.github.io/vellumplot/reference/after_stat.md)
  ([\#557](https://github.com/r-vellum/vellumplot/issues/557),
  [\#563](https://github.com/r-vellum/vellumplot/issues/563),
  [\#577](https://github.com/r-vellum/vellumplot/issues/577)).

- [`mark_label()`](https://r-vellum.github.io/vellumplot/reference/mark_text.md)
  maps `linewidth` and `linetype` on its border and takes `text_color`,
  as ggplot2 4.0’s `geom_label()`
  ([\#621](https://github.com/r-vellum/vellumplot/issues/621)).

- [`plot_provenance()`](https://r-vellum.github.io/vellumplot/reference/plot_provenance.md)
  and
  [`provenance_join()`](https://r-vellum.github.io/vellumplot/reference/provenance_join.md)
  map each drawn element to the rows it draws
  ([\#560](https://github.com/r-vellum/vellumplot/issues/560)).

- [`spec_to_json()`](https://r-vellum.github.io/vellumplot/reference/spec_to_json.md)
  saves per-row tooltips and other interactive arguments that name a
  column or a constant
  ([\#532](https://github.com/r-vellum/vellumplot/issues/532)).

- [`spec_to_vegalite()`](https://r-vellum.github.io/vellumplot/reference/spec_to_vegalite.md)
  passes the `%-d`, `%_d` and `%0d` padding flags of `date_labels`
  through to Vega-Lite
  ([\#585](https://github.com/r-vellum/vellumplot/issues/585)).

### Bug fixes

#### Scales, axes and legends

- An `hms` column trains a time scale labelled with clock times, on an
  axis and on a colour, fill, size or alpha legend, and
  [`spec_to_json()`](https://r-vellum.github.io/vellumplot/reference/spec_to_json.md)
  keeps it ([\#519](https://github.com/r-vellum/vellumplot/issues/519),
  [\#531](https://github.com/r-vellum/vellumplot/issues/531)).

- Stats such as
  [`mark_histogram()`](https://r-vellum.github.io/vellumplot/reference/mark_histogram.md)
  and
  [`mark_density()`](https://r-vellum.github.io/vellumplot/reference/mark_tile.md)
  keep dates, date-times and times of day, so their axes label them as
  ggplot2 does
  ([\#554](https://github.com/r-vellum/vellumplot/issues/554)).

- `scale_x_time(date_breaks = )` steps a time-of-day axis by its
  interval; date and time scales check `date_breaks` and
  `date_minor_breaks` when the scale is built, suggesting intervals such
  as “30 mins”
  ([\#556](https://github.com/r-vellum/vellumplot/issues/556),
  [\#578](https://github.com/r-vellum/vellumplot/issues/578),
  [\#636](https://github.com/r-vellum/vellumplot/issues/636)).

- A function as `limits` on a position scale, also on a free facet
  scale, removes the rows outside its limits before the stat, as ggplot2
  ([\#579](https://github.com/r-vellum/vellumplot/issues/579),
  [\#583](https://github.com/r-vellum/vellumplot/issues/583)).

- Discrete scales call a `breaks` function with their levels, and
  discrete legends show an NA key exactly when the data has missing
  values that `limits` or `breaks` do not leave out, as ggplot2
  ([\#486](https://github.com/r-vellum/vellumplot/issues/486),
  [\#498](https://github.com/r-vellum/vellumplot/issues/498)).

- Binned colour, fill and size scales refuse dates, as ggplot2 does
  ([\#494](https://github.com/r-vellum/vellumplot/issues/494)).

- Log10 axes label breaks as ggplot2 does, writing `1e+03` rather than
  `1000` when fixed notation would be wider
  ([\#632](https://github.com/r-vellum/vellumplot/issues/632)).

- Secondary axes work with free
  [`facet_grid()`](https://r-vellum.github.io/vellumplot/reference/facet_wrap.md)
  scales, label their breaks with the primary axis’s digits, and put
  [`guide_axis_logticks()`](https://r-vellum.github.io/vellumplot/reference/guide_axis.md)
  at their own values;
  [`dup_axis()`](https://r-vellum.github.io/vellumplot/reference/sec_axis.md)
  repeats minor ticks only from its scale’s own `guide`
  ([\#491](https://github.com/r-vellum/vellumplot/issues/491),
  [\#567](https://github.com/r-vellum/vellumplot/issues/567),
  [\#601](https://github.com/r-vellum/vellumplot/issues/601),
  [\#602](https://github.com/r-vellum/vellumplot/issues/602)).

- `guides(x.sec = , y.sec = )` and `sec_axis(guide = )` warn when a
  secondary axis keeps the default axis guide, naming
  [`coord_radial()`](https://r-vellum.github.io/vellumplot/reference/coord_polar.md)
  there ([\#522](https://github.com/r-vellum/vellumplot/issues/522),
  [\#552](https://github.com/r-vellum/vellumplot/issues/552)).

- Axis ticks use butt caps, so they end at their length;
  `theme(axis.line = element_line())` draws a black axis line under the
  default theme;
  [`theme_cyberpunk()`](https://r-vellum.github.io/vellumplot/reference/theme_gray.md)
  draws a bare axis line in its light foreground colour
  ([\#536](https://github.com/r-vellum/vellumplot/issues/536),
  [\#549](https://github.com/r-vellum/vellumplot/issues/549),
  [\#553](https://github.com/r-vellum/vellumplot/issues/553)).

#### Marks and positions

- Colour-mapped marks, and layers whose rows differ in `alpha`,
  `linetype` or `linewidth`, paint overlapping elements in row order, as
  ggplot2 does;
  [`mark_text()`](https://r-vellum.github.io/vellumplot/reference/mark_text.md)
  and
  [`mark_label()`](https://r-vellum.github.io/vellumplot/reference/mark_text.md)
  labels paint in row order, each in its own colour, alpha and size
  ([\#551](https://github.com/r-vellum/vellumplot/issues/551),
  [\#574](https://github.com/r-vellum/vellumplot/issues/574),
  [\#575](https://github.com/r-vellum/vellumplot/issues/575)).

- `fill = NA` leaves bars, areas, tiles, polygons and the other filled
  marks hollow, as ggplot2
  ([\#576](https://github.com/r-vellum/vellumplot/issues/576)).

- `mark_point(shape = NA)` removes its points with the “Removed n rows”
  warning, as ggplot2 does
  ([\#508](https://github.com/r-vellum/vellumplot/issues/508)).

- [`mark_label()`](https://r-vellum.github.io/vellumplot/reference/mark_text.md)
  turns its box and text by `angle`, as ggplot2’s `geom_label()` does
  ([\#607](https://github.com/r-vellum/vellumplot/issues/607)).

- [`mark_density()`](https://r-vellum.github.io/vellumplot/reference/mark_tile.md)
  evaluates each curve over the trained x scale, so fixed facets share
  one range
  ([\#529](https://github.com/r-vellum/vellumplot/issues/529)).

- [`mark_pie()`](https://r-vellum.github.io/vellumplot/reference/mark_pie.md)
  and
  [`mark_donut()`](https://r-vellum.github.io/vellumplot/reference/mark_pie.md)
  without a `value` abort with a message naming it
  ([\#496](https://github.com/r-vellum/vellumplot/issues/496)).

- [`mark_bar()`](https://r-vellum.github.io/vellumplot/reference/mark_point.md)
  bars and
  [`mark_tile()`](https://r-vellum.github.io/vellumplot/reference/mark_tile.md)
  tiles wider than their band widen a discrete axis, as ggplot2
  ([\#547](https://github.com/r-vellum/vellumplot/issues/547),
  [\#590](https://github.com/r-vellum/vellumplot/issues/590)).

- [`position_nudge()`](https://r-vellum.github.io/vellumplot/reference/position.md)
  moves every mark along a discrete axis and widens it, and moves both
  ends of a bar nudged along its length, as ggplot2
  ([\#591](https://github.com/r-vellum/vellumplot/issues/591),
  [\#617](https://github.com/r-vellum/vellumplot/issues/617),
  [\#620](https://github.com/r-vellum/vellumplot/issues/620)).

#### Coords and facets

- [`coord_trans()`](https://r-vellum.github.io/vellumplot/reference/coord_trans.md)
  pads its axes in the transformed space, so a log axis over a wide
  positive range no longer errors
  ([\#610](https://github.com/r-vellum/vellumplot/issues/610)).

- `coord_cartesian(expand = FALSE)` fills an `NA` limit on a discrete
  axis from the end bar’s edge, as ggplot2
  ([\#616](https://github.com/r-vellum/vellumplot/issues/616)).

- [`coord_radial()`](https://r-vellum.github.io/vellumplot/reference/coord_polar.md)
  draws a partial arc from `start` to `end` and pads a discrete angle or
  radius by 0.6 of a band;
  [`coord_polar()`](https://r-vellum.github.io/vellumplot/reference/coord_polar.md)
  and
  [`coord_radial()`](https://r-vellum.github.io/vellumplot/reference/coord_polar.md)
  draw ticks on the radius axis, as ggplot2
  ([\#487](https://github.com/r-vellum/vellumplot/issues/487),
  [\#546](https://github.com/r-vellum/vellumplot/issues/546),
  [\#595](https://github.com/r-vellum/vellumplot/issues/595)).

- [`facet_grid()`](https://r-vellum.github.io/vellumplot/reference/facet_wrap.md)
  with free scales draws axes only on the outer panels, and
  [`facet_wrap()`](https://r-vellum.github.io/vellumplot/reference/facet_wrap.md)
  lays out three panels in one row, as ggplot2
  ([\#535](https://github.com/r-vellum/vellumplot/issues/535),
  [\#537](https://github.com/r-vellum/vellumplot/issues/537)).

- Top facet strips sit between a secondary x axis and the panels, and
  `theme(strip.placement = )` moves them outside it, as ggplot2
  ([\#631](https://github.com/r-vellum/vellumplot/issues/631)).

#### Specs and provenance

- [`spec_from_json()`](https://r-vellum.github.io/vellumplot/reference/spec_to_json.md)
  checks every layer’s fields against the data, refuses unknown stats,
  empty facets, malformed inline dates, unknown time zones, scale limits
  that are not two values and date intervals the axis cannot step by,
  naming the field
  ([\#533](https://github.com/r-vellum/vellumplot/issues/533),
  [\#538](https://github.com/r-vellum/vellumplot/issues/538),
  [\#550](https://github.com/r-vellum/vellumplot/issues/550),
  [\#637](https://github.com/r-vellum/vellumplot/issues/637)).

- [`spec_from_json()`](https://r-vellum.github.io/vellumplot/reference/spec_to_json.md)
  and
  [`spec_from_vegalite()`](https://r-vellum.github.io/vellumplot/reference/spec_to_vegalite.md)
  read dates strictly, take epoch milliseconds and month names, keep a
  date-time’s local time zone, and read a facet on a non-syntactic
  column such as `a-b`
  ([\#534](https://github.com/r-vellum/vellumplot/issues/534),
  [\#545](https://github.com/r-vellum/vellumplot/issues/545)).

- [`spec_to_json()`](https://r-vellum.github.io/vellumplot/reference/spec_to_json.md)
  and
  [`spec_to_vegalite()`](https://r-vellum.github.io/vellumplot/reference/spec_to_vegalite.md)
  serialise date and date-time scale limits and breaks
  ([\#497](https://github.com/r-vellum/vellumplot/issues/497)).

- Untrusted specs resolve scale transforms only from scales, refuse more
  than 1,000 scale breaks or labels, and refuse a constant layer setting
  of the wrong type
  ([\#606](https://github.com/r-vellum/vellumplot/issues/606),
  [\#627](https://github.com/r-vellum/vellumplot/issues/627),
  [\#628](https://github.com/r-vellum/vellumplot/issues/628)).

- [`spec_diagnose()`](https://r-vellum.github.io/vellumplot/reference/spec_diagnose.md)
  and
  [`plot_lint()`](https://r-vellum.github.io/vellumplot/reference/plot_lint.md)
  warn about a selection that
  [`condition()`](https://r-vellum.github.io/vellumplot/reference/condition.md),
  [`filter_by()`](https://r-vellum.github.io/vellumplot/reference/filter_by.md)
  or
  [`bind_scale()`](https://r-vellum.github.io/vellumplot/reference/bind_scale.md)
  uses but nothing declares
  ([\#504](https://github.com/r-vellum/vellumplot/issues/504)).

- Plots with repelled labels keep their provenance, and
  [`provenance_join()`](https://r-vellum.github.io/vellumplot/reference/provenance_join.md)
  gives unkeyed labels and lines their own pixel boxes
  ([\#581](https://github.com/r-vellum/vellumplot/issues/581),
  [\#582](https://github.com/r-vellum/vellumplot/issues/582)).

#### Vega-Lite export and import

[`spec_to_vegalite()`](https://r-vellum.github.io/vellumplot/reference/spec_to_vegalite.md)
output now draws in Vega-Lite much as vellumplot draws the plot, and
[`spec_from_vegalite()`](https://r-vellum.github.io/vellumplot/reference/spec_to_vegalite.md)
reads more of it back:

- colours: default mark colours, default discrete colours and continuous
  gradients, constant colours as hex, `na.value`, the midpoint of
  [`scale_colour_gradient2()`](https://r-vellum.github.io/vellumplot/reference/scale_color_continuous.md),
  binned colours as a threshold scale, identity colours as a null scale,
  and a mark’s `color`, `fill` and `stroke` read back as constants
  ([\#488](https://github.com/r-vellum/vellumplot/issues/488),
  [\#501](https://github.com/r-vellum/vellumplot/issues/501),
  [\#512](https://github.com/r-vellum/vellumplot/issues/512),
  [\#513](https://github.com/r-vellum/vellumplot/issues/513),
  [\#524](https://github.com/r-vellum/vellumplot/issues/524),
  [\#527](https://github.com/r-vellum/vellumplot/issues/527),
  [\#539](https://github.com/r-vellum/vellumplot/issues/539),
  [\#586](https://github.com/r-vellum/vellumplot/issues/586),
  [\#625](https://github.com/r-vellum/vellumplot/issues/625),
  [\#633](https://github.com/r-vellum/vellumplot/issues/633));
- fill and outline kept apart on bars, areas, tiles, pies, bordered
  points and box plots, with stroke width and opacity
  ([\#502](https://github.com/r-vellum/vellumplot/issues/502),
  [\#511](https://github.com/r-vellum/vellumplot/issues/511),
  [\#543](https://github.com/r-vellum/vellumplot/issues/543),
  [\#570](https://github.com/r-vellum/vellumplot/issues/570),
  [\#584](https://github.com/r-vellum/vellumplot/issues/584),
  [\#619](https://github.com/r-vellum/vellumplot/issues/619));
- point shapes Vega can draw, sizes as the areas vellumplot draws,
  discrete and date or time size scales, and non-vellumplot size stops
  read back ([\#489](https://github.com/r-vellum/vellumplot/issues/489),
  [\#517](https://github.com/r-vellum/vellumplot/issues/517),
  [\#542](https://github.com/r-vellum/vellumplot/issues/542),
  [\#544](https://github.com/r-vellum/vellumplot/issues/544),
  [\#571](https://github.com/r-vellum/vellumplot/issues/571));
- bins of histograms and
  [`mark_freqpoly()`](https://r-vellum.github.io/vellumplot/reference/mark_histogram.md),
  stack order,
  [`mark_pie()`](https://r-vellum.github.io/vellumplot/reference/mark_pie.md)
  and
  [`mark_donut()`](https://r-vellum.github.io/vellumplot/reference/mark_pie.md)
  as arcs with their hole, and rules at a constant intercept as a datum
  ([\#594](https://github.com/r-vellum/vellumplot/issues/594),
  [\#596](https://github.com/r-vellum/vellumplot/issues/596),
  [\#615](https://github.com/r-vellum/vellumplot/issues/615),
  [\#622](https://github.com/r-vellum/vellumplot/issues/622),
  [\#623](https://github.com/r-vellum/vellumplot/issues/623),
  [\#626](https://github.com/r-vellum/vellumplot/issues/626),
  [\#630](https://github.com/r-vellum/vellumplot/issues/630));
- axes: explicit `breaks`, open-ended limits,
  [`labs()`](https://r-vellum.github.io/vellumplot/reference/labs.md)
  titles, ticks and `date_labels` of date and time-of-day axes, UTC
  labelling and named time zones, `date_minor_breaks`, and quantitative
  axes without invented limits
  ([\#514](https://github.com/r-vellum/vellumplot/issues/514),
  [\#515](https://github.com/r-vellum/vellumplot/issues/515),
  [\#516](https://github.com/r-vellum/vellumplot/issues/516),
  [\#530](https://github.com/r-vellum/vellumplot/issues/530),
  [\#541](https://github.com/r-vellum/vellumplot/issues/541),
  [\#573](https://github.com/r-vellum/vellumplot/issues/573),
  [\#592](https://github.com/r-vellum/vellumplot/issues/592),
  [\#598](https://github.com/r-vellum/vellumplot/issues/598),
  [\#642](https://github.com/r-vellum/vellumplot/issues/642));
- level order: facet and discrete levels with missing values last,
  `sort` arrays, and the “NA” label
  ([\#490](https://github.com/r-vellum/vellumplot/issues/490),
  [\#493](https://github.com/r-vellum/vellumplot/issues/493),
  [\#518](https://github.com/r-vellum/vellumplot/issues/518));
- field names with dots or brackets, such as `Sepal.Length`, and hidden
  legends ([\#507](https://github.com/r-vellum/vellumplot/issues/507),
  [\#618](https://github.com/r-vellum/vellumplot/issues/618)).

### Performance

- [`mark_point()`](https://r-vellum.github.io/vellumplot/reference/mark_point.md)
  compiles large layers about five times faster by parsing each distinct
  shape once
  ([\#505](https://github.com/r-vellum/vellumplot/issues/505)).

- Date and time scales keep at most 1,000 of the breaks a very fine
  `date_breaks` or `date_minor_breaks` interval gives, with a warning,
  instead of running for minutes
  ([\#638](https://github.com/r-vellum/vellumplot/issues/638)).

- [`animate()`](https://r-vellum.github.io/vellumplot/reference/animate.md)
  calls a position scale’s `limits` function once for the range of all
  the data ([\#641](https://github.com/r-vellum/vellumplot/issues/641)).

- [`spec_from_vegalite()`](https://r-vellum.github.io/vellumplot/reference/spec_to_vegalite.md)
  reads long columns of local date-times quickly
  ([\#572](https://github.com/r-vellum/vellumplot/issues/572)).

### Documentation

- The “Differences from ggplot2” article explains that `linewidth` is in
  lwd units, that `alpha` fades outlines and
  [`mark_label()`](https://r-vellum.github.io/vellumplot/reference/mark_text.md)
  borders and text, that a discrete axis is padded by half a band, and
  that a `limits` function giving a free panel descending limits
  reverses its axis
  ([\#510](https://github.com/r-vellum/vellumplot/issues/510),
  [\#580](https://github.com/r-vellum/vellumplot/issues/580),
  [\#608](https://github.com/r-vellum/vellumplot/issues/608),
  [\#609](https://github.com/r-vellum/vellumplot/issues/609),
  [\#614](https://github.com/r-vellum/vellumplot/issues/614),
  [\#640](https://github.com/r-vellum/vellumplot/issues/640)).

- [`scale_x_date()`](https://r-vellum.github.io/vellumplot/reference/scale_x_date.md)
  and the date colour scales say that `date_labels` flags such as
  `"%-d"` print literally on macOS and Windows
  ([\#639](https://github.com/r-vellum/vellumplot/issues/639)).

### Build system, external dependencies

- vellumplot requires vellum 0.21.0
  ([\#643](https://github.com/r-vellum/vellumplot/issues/643)).

## vellumplot 0.28.0

### Breaking changes

- A named `scale_*_manual()` palette uses its names as the default
  limits, as in ggplot2: levels it does not name are left out of the
  legend and drawn in `na.value`. To keep every level in the legend,
  name every level in `values` or pass `limits`. A partly named `values`
  is now matched by name and its unnamed values are ignored; name every
  value, or drop all names to match by position
  ([\#460](https://github.com/r-vellum/vellumplot/issues/460),
  [\#450](https://github.com/r-vellum/vellumplot/issues/450)).

- A date or date-time mapped to `color` or `fill` gets a continuous
  scale with a colourbar and date labels, as in ggplot2, instead of one
  key per value. Use `factor(date)` or an explicit discrete scale to
  keep one key per date
  ([\#461](https://github.com/r-vellum/vellumplot/issues/461)).

- [`pattern_hatch()`](https://r-vellum.github.io/vellumplot/reference/pattern_hatch.md)
  turns its lines counter-clockwise from horizontal, as
  [`pattern_stripe()`](https://r-vellum.github.io/vellumplot/reference/patterns.md)
  does at the same `angle`. A hatch at an angle other than 0 or 90 is
  mirrored compared with before; negate the angle to keep the old look.
  This needs vellum 0.20.0, which vellumplot now requires
  ([\#451](https://github.com/r-vellum/vellumplot/issues/451),
  [\#483](https://github.com/r-vellum/vellumplot/issues/483)).

### New features

- [`theme()`](https://r-vellum.github.io/vellumplot/reference/theme_gray.md)
  styles secondary-axis ticks on their own with `axis.ticks.x.top` and
  `axis.ticks.y.right`, and
  [`dup_axis()`](https://r-vellum.github.io/vellumplot/reference/sec_axis.md)
  repeats the primary axis’s minor ticks, as in ggplot2
  ([\#478](https://github.com/r-vellum/vellumplot/issues/478),
  [\#482](https://github.com/r-vellum/vellumplot/issues/482)).

- [`mark_violin()`](https://r-vellum.github.io/vellumplot/reference/mark_violin.md),
  [`mark_dotplot()`](https://r-vellum.github.io/vellumplot/reference/mark_violin.md)
  and
  [`mark_ellipse()`](https://r-vellum.github.io/vellumplot/reference/mark_ellipse.md)
  use a mapped `weight`, as in ggplot2
  ([\#440](https://github.com/r-vellum/vellumplot/issues/440)).

- [`mark_violin()`](https://r-vellum.github.io/vellumplot/reference/mark_violin.md)
  and
  [`mark_ridgeline()`](https://r-vellum.github.io/vellumplot/reference/mark_violin.md)
  take a bandwidth `bw`
  ([\#434](https://github.com/r-vellum/vellumplot/issues/434)).

### Minor improvements and fixes

- [`coord_polar()`](https://r-vellum.github.io/vellumplot/reference/coord_polar.md)
  spans its angle and radius axes over exactly their data range, as
  ggplot2 does
  ([\#431](https://github.com/r-vellum/vellumplot/issues/431)).

- Stacked bars under `coord_polar(theta = "y")` sweep their total on the
  angle scale, and unstacked bars sweep an angle that shows their value,
  as in ggplot2
  ([\#466](https://github.com/r-vellum/vellumplot/issues/466),
  [\#444](https://github.com/r-vellum/vellumplot/issues/444)).

- Polar bars follow a transformed length scale such as
  [`scale_y_sqrt()`](https://r-vellum.github.io/vellumplot/reference/scale_x_continuous.md)
  ([\#465](https://github.com/r-vellum/vellumplot/issues/465)).

- A pie from `mark_bar(x = 1)` under `coord_polar(theta = "y")` draws
  instead of failing
  ([\#442](https://github.com/r-vellum/vellumplot/issues/442)).

- `mark_bar(position = "dodge")` and `"dodge2"` place bars side by side,
  and a constant `mark_bar(width =)` narrows bars, under
  [`coord_polar()`](https://r-vellum.github.io/vellumplot/reference/coord_polar.md)
  and
  [`coord_radial()`](https://r-vellum.github.io/vellumplot/reference/coord_polar.md)
  ([\#428](https://github.com/r-vellum/vellumplot/issues/428),
  [\#427](https://github.com/r-vellum/vellumplot/issues/427)).

- [`mark_bar()`](https://r-vellum.github.io/vellumplot/reference/mark_point.md)
  with a discrete `y` draws each bar from 0 to its level, in Cartesian
  and polar coordinates
  ([\#429](https://github.com/r-vellum/vellumplot/issues/429),
  [\#443](https://github.com/r-vellum/vellumplot/issues/443)).

- [`spec_from_json()`](https://r-vellum.github.io/vellumplot/reference/spec_to_json.md)
  loads a polar spec saved without `expand` with its padded axes
  ([\#445](https://github.com/r-vellum/vellumplot/issues/445)).

- [`mark_smooth()`](https://r-vellum.github.io/vellumplot/reference/mark_histogram.md)
  chooses its method and default formula once per layer and says which;
  `method = "gam"` fits by REML with a shrinkage spline; it falls back
  to `lm` with a message when mgcv is not installed; and it skips a
  group its model cannot fit with a warning, all as ggplot2 does
  ([\#447](https://github.com/r-vellum/vellumplot/issues/447),
  [\#432](https://github.com/r-vellum/vellumplot/issues/432),
  [\#464](https://github.com/r-vellum/vellumplot/issues/464),
  [\#436](https://github.com/r-vellum/vellumplot/issues/436)).

- [`mark_ridgeline()`](https://r-vellum.github.io/vellumplot/reference/mark_violin.md)
  smooths all its ridges with one joint bandwidth and scales them
  against the panel’s tallest density, as ggridges does
  ([\#455](https://github.com/r-vellum/vellumplot/issues/455),
  [\#463](https://github.com/r-vellum/vellumplot/issues/463)).

- An unused factor level no longer warns that a grouped stat or
  [`mark_summary()`](https://r-vellum.github.io/vellumplot/reference/mark_boxplot.md)
  skips it ([\#435](https://github.com/r-vellum/vellumplot/issues/435),
  [\#448](https://github.com/r-vellum/vellumplot/issues/448)).

- [`mark_outlier_label()`](https://r-vellum.github.io/vellumplot/reference/mark_outlier_label.md)
  on a discrete x judges and places outliers per x category
  ([\#438](https://github.com/r-vellum/vellumplot/issues/438)).

- [`mark_contour()`](https://r-vellum.github.io/vellumplot/reference/mark_contour.md)
  with a `z` surface leaves out grid positions a log axis cannot show
  instead of failing
  ([\#437](https://github.com/r-vellum/vellumplot/issues/437)).

- A stat mark keeps its other interactivity arguments when `data_id`
  varies within an element, and warns that it drops it
  ([\#439](https://github.com/r-vellum/vellumplot/issues/439)).

- [`animate()`](https://r-vellum.github.io/vellumplot/reference/animate.md)
  gives each stat warning once per animation instead of once per
  keyframe ([\#456](https://github.com/r-vellum/vellumplot/issues/456)).

- [`spec_to_vegalite()`](https://r-vellum.github.io/vellumplot/reference/spec_to_vegalite.md)
  writes each field’s Vega-Lite `type`, so numeric and date axes stay
  continuous; keeps the order of factor levels; and exports a bar
  chart’s counts, weighted sums and horizontal orientation
  ([\#446](https://github.com/r-vellum/vellumplot/issues/446),
  [\#462](https://github.com/r-vellum/vellumplot/issues/462),
  [\#430](https://github.com/r-vellum/vellumplot/issues/430)).

- [`spec_from_vegalite()`](https://r-vellum.github.io/vellumplot/reference/spec_to_vegalite.md)
  reads a bar’s `mark.orient`, and ignores it when an aggregate or
  binned channel fixes the bar direction
  ([\#449](https://github.com/r-vellum/vellumplot/issues/449),
  [\#457](https://github.com/r-vellum/vellumplot/issues/457)).

- [`spec_to_json()`](https://r-vellum.github.io/vellumplot/reference/spec_to_json.md)
  and `spec_to_vegalite(json = TRUE)` write every number exactly
  ([\#453](https://github.com/r-vellum/vellumplot/issues/453)).

- [`summary()`](https://rdrr.io/r/base/summary.html) shows a pattern or
  gradient fill as the call that builds it, with its stops, coordinates
  and other non-default arguments
  ([\#454](https://github.com/r-vellum/vellumplot/issues/454),
  [\#458](https://github.com/r-vellum/vellumplot/issues/458)).

- An axis keeps a break that sits exactly on either end of the data
  range ([\#470](https://github.com/r-vellum/vellumplot/issues/470)).

- `guide_legend(nested = TRUE)` above or below the panels wraps into
  rows instead of being left out
  ([\#477](https://github.com/r-vellum/vellumplot/issues/477)).

- `mark_*()` ignores arguments no mark reads, with ggplot2’s warning,
  and an unnamed argument in a mark’s `...` gives an error naming the
  mark and the argument’s position
  ([\#441](https://github.com/r-vellum/vellumplot/issues/441),
  [\#452](https://github.com/r-vellum/vellumplot/issues/452)).

- [`mark_count()`](https://r-vellum.github.io/vellumplot/reference/mark_count.md)
  messages name
  [`mark_count()`](https://r-vellum.github.io/vellumplot/reference/mark_count.md)
  instead of
  [`mark_point()`](https://r-vellum.github.io/vellumplot/reference/mark_point.md)
  ([\#433](https://github.com/r-vellum/vellumplot/issues/433)).

## vellumplot 0.27.0

### Breaking changes

- `breaks = NULL` hides the breaks on every scale, as in ggplot2: no
  ticks, labels or grid lines on an axis, and no legend for a legend
  scale. It used to compute the default breaks; omit the argument or
  pass
  [`waiver()`](https://r-vellum.github.io/vellumplot/reference/waiver.md)
  for those
  ([\#426](https://github.com/r-vellum/vellumplot/issues/426)).

- Free facet scales under
  [`coord_flip()`](https://r-vellum.github.io/vellumplot/reference/coord_cartesian.md)
  free the axis as drawn, as in ggplot2: `scales = "free_x"` now frees
  the horizontal axis, which shows the `y` aesthetic. Swap `"free_x"`
  and `"free_y"` on flipped plots to keep the old result;
  `resolve_scale(x =, y =)` also refers to the drawn axes.
  `facet_grid(space =)` now works with
  [`coord_flip()`](https://r-vellum.github.io/vellumplot/reference/coord_cartesian.md)
  ([\#411](https://github.com/r-vellum/vellumplot/issues/411)).

- [`scale_x_binned()`](https://r-vellum.github.io/vellumplot/reference/scale_x_binned.md)
  and
  [`scale_y_binned()`](https://r-vellum.github.io/vellumplot/reference/scale_x_binned.md)
  gain `show.limits` and, as in ggplot2, no longer tick the outer bin
  edges by default; use `show.limits = TRUE` for the old look. Explicit
  `breaks` are framed by `range(data, breaks)`: every break is kept and
  the outer bins run to the data’s extremes
  ([\#418](https://github.com/r-vellum/vellumplot/issues/418)).

- Edge-width and edge-alpha scales drop values outside their limits, as
  in ggraph: an edge with an out-of-limits width is no longer drawn. The
  new `oob` argument of
  [`scale_edge_width()`](https://r-vellum.github.io/vellumplot/reference/scale_edge_width.md)
  and
  [`scale_edge_alpha()`](https://r-vellum.github.io/vellumplot/reference/scale_edge.md)
  brings back the old look with `oob = "squish"`
  ([\#413](https://github.com/r-vellum/vellumplot/issues/413)).

### New features

- [`scale_color_continuous()`](https://r-vellum.github.io/vellumplot/reference/scale_color_continuous.md)
  and
  [`scale_fill_continuous()`](https://r-vellum.github.io/vellumplot/reference/scale_color_continuous.md)
  take `na.value`
  ([\#412](https://github.com/r-vellum/vellumplot/issues/412)).

- Scale and
  [`coord_trans()`](https://r-vellum.github.io/vellumplot/reference/coord_trans.md)
  transforms accept every scales transform name, such as `"exp"` and
  `"reciprocal"`; decreasing transforms run their axis as in ggplot2
  ([\#417](https://github.com/r-vellum/vellumplot/issues/417)).

- New article “Differences from ggplot2” lists where vellumplot
  deliberately differs from ggplot2 and how to get the ggplot2 result
  ([\#415](https://github.com/r-vellum/vellumplot/issues/415)).

### Minor improvements and fixes

- Lines, paths, steps and frequency polygons with a continuous colour
  colour each segment from its start vertex, as in ggplot2, so colours
  along such lines shift by half a segment
  ([\#425](https://github.com/r-vellum/vellumplot/issues/425)).

- Colours mapped to `NA` and `NA`
  [`mark_rule()`](https://r-vellum.github.io/vellumplot/reference/mark_point.md)
  intercepts are removed with the “Removed n rows” warning, and a line
  or step drops a removed end row before it is drawn
  ([\#414](https://github.com/r-vellum/vellumplot/issues/414)).

- [`mark_abline()`](https://r-vellum.github.io/vellumplot/reference/mark_abline.md)
  removes a line missing its slope or intercept with a warning
  ([\#423](https://github.com/r-vellum/vellumplot/issues/423)).

- Scales accept `breaks = waiver()` and compute the default breaks
  ([\#416](https://github.com/r-vellum/vellumplot/issues/416)).

- Default axis and legend labels switch to scientific notation for huge
  and tiny values
  ([\#420](https://github.com/r-vellum/vellumplot/issues/420)).

- A horizontal
  [`guide_coloursteps()`](https://r-vellum.github.io/vellumplot/reference/guides.md)
  without `barwidth` shortens to fit the legend and thins its labels
  instead of dropping the legend
  ([\#421](https://github.com/r-vellum/vellumplot/issues/421)).

- The alt text of a math label reads braces, compound fractions and n-th
  roots correctly
  ([\#419](https://github.com/r-vellum/vellumplot/issues/419)).

## vellumplot 0.26.0

### Breaking changes

- A scale’s default `oob` censors, as in ggplot2. On a position scale,
  rows outside `limits` are removed with a warning before the stat, and
  lines and areas break there. Use `oob = "keep"` for the old behaviour,
  or
  [`coord_cartesian()`](https://r-vellum.github.io/vellumplot/reference/coord_cartesian.md),
  which no longer censors, to zoom. A continuous colour or fill outside
  `limits` takes `na.value`, a size, or a segment’s linewidth, outside
  them draws nothing (the row is removed with the warning), and an alpha
  outside them draws the mark opaque. A line or step keeps a censored
  linewidth inside a series and drops it at the ends (see below). Binned
  scales still squish.

- After the stat, only layers that draw one element per row (bars,
  points, text, tiles) are censored again; lines, areas, densities,
  smooth bands and contours are clipped. A
  [`mark_rule()`](https://r-vellum.github.io/vellumplot/reference/mark_point.md)
  outside the limits is removed with the warning, as ggplot2 removes a
  `geom_hline()`;
  [`mark_abline()`](https://r-vellum.github.io/vellumplot/reference/mark_abline.md)
  is not censored, and
  [`spec_to_vegalite()`](https://r-vellum.github.io/vellumplot/reference/spec_to_vegalite.md)
  does not export the censoring.

- Fill legend entries are keyed by their aesthetic: a fill legend’s
  swatch keys (`legend:color:<v>`, as reported to Shiny inputs) become
  `legend:fill:<v>`, bivariate and binned fill included, so a screen
  reader names the series “fill”. A fill legend merged with a colour
  legend keeps `legend:color:<v>`. Collected legends of one variable on
  colour in one cell and on fill in another no longer highlight each
  other’s marks.

- [`mark_histogram()`](https://r-vellum.github.io/vellumplot/reference/mark_histogram.md),
  [`mark_freqpoly()`](https://r-vellum.github.io/vellumplot/reference/mark_histogram.md)
  and
  [`mark_bin2d()`](https://r-vellum.github.io/vellumplot/reference/mark_tile.md)
  lay their bins over the trained range of the panel’s position scale,
  as ggplot2 does, so facet panels share breaks and other layers or
  `limits` widen the bins.

- These bin stats remove rows outside the scale’s limits before binning,
  unless `oob` squishes or keeps them.

- [`mark_bin2d()`](https://r-vellum.github.io/vellumplot/reference/mark_tile.md)
  lays its bins by ggplot2 4.0’s `geom_bin_2d()` rule (width range /
  (`bins` - 1), aligned to 0), so its counts match ggplot2’s.

- Stats on a transformed position scale compute in transformed space, as
  in ggplot2: bins, hexes, smooths, quantiles, ellipses, hulls,
  contours, densities, dot plots, summaries and
  [`add_marginal()`](https://r-vellum.github.io/vellumplot/reference/add_marginal.md).
  Window lines (`mark_line(window =)`) still compute on the data values.

- On a transformed scale, `binwidth`, `boundary` and `center`
  (histograms, dot plots) and `width`/`height` (2-D bins, hexes) are in
  transformed units; `breaks` stay in data units.

- [`mark_boxplot()`](https://r-vellum.github.io/vellumplot/reference/mark_boxplot.md),
  [`mark_halfeye()`](https://r-vellum.github.io/vellumplot/reference/mark_halfeye.md),
  [`mark_interval()`](https://r-vellum.github.io/vellumplot/reference/mark_halfeye.md)
  and
  [`mark_outlier_label()`](https://r-vellum.github.io/vellumplot/reference/mark_outlier_label.md)
  summarise in transformed space on a transformed value axis, so a log
  axis applies the 1.5 IQR rule to the logged values. On
  [`scale_y_binned()`](https://r-vellum.github.io/vellumplot/reference/scale_x_binned.md)
  they summarise the binned values.

- [`mark_bin2d()`](https://r-vellum.github.io/vellumplot/reference/mark_tile.md)
  returns its cell edges as `xmin`, `xmax`, `ymin` and `ymax`.

- A stat output on a transformed scale that falls outside the
  transform’s range stops at the axis origin instead of folding back.

- Stacking (`position = "stack"` / `"fill"`) on a transformed value axis
  adds the transformed heights, as ggplot2 does.

- `labels = NULL` on a scale hides its labels, as in ggplot2. The
  default of every scale’s `labels` is now
  [`waiver()`](https://r-vellum.github.io/vellumplot/reference/waiver.md)
  (new); pass
  [`waiver()`](https://r-vellum.github.io/vellumplot/reference/waiver.md)
  or drop the argument to get the computed labels.

- The binned scales (`scale_*_steps*()`, `_fermenter()`, `_viridis_b()`,
  `scale_*_binned()` with the default style,
  [`scale_size_binned()`](https://r-vellum.github.io/vellumplot/reference/scale_size.md))
  no longer label their outer class boundaries (the limits), as in
  ggplot2. The classic styles (`"quantile"`, `"jenks"`, …) still label
  every boundary.

- The new `show.limits = TRUE` on the binned scales labels the limits
  again; `show.limits` of
  [`guide_coloursteps()`](https://r-vellum.github.io/vellumplot/reference/guides.md)
  and
  [`guide_bins()`](https://r-vellum.github.io/vellumplot/reference/guide_bins.md)
  now defaults to `NULL`, following the scale.

- A numeric column on an axis with an explicit discrete scale is drawn
  as categories, as in ggplot2, when every layer on the axis can draw
  categories.

- [`mark_histogram()`](https://r-vellum.github.io/vellumplot/reference/mark_histogram.md)
  and
  [`mark_freqpoly()`](https://r-vellum.github.io/vellumplot/reference/mark_histogram.md)
  abort when the binned position is discrete or when both `x` and `y`
  are mapped, as ggplot2’s `stat_bin()` does, with error class
  `vellumplot_stat_bin_input`.

- [`plot_manifest()`](https://r-vellum.github.io/vellumplot/reference/plot_manifest.md)’s
  `spec_hash` for a plot with a pattern fill hashes the whole spec.

- [`position_dodge2()`](https://r-vellum.github.io/vellumplot/reference/position.md)
  gives every row at an x its own slot, as ggplot2 does, leaves a lone
  element at full width, and honours a box plot’s `padding`.

- [`mark_violin()`](https://r-vellum.github.io/vellumplot/reference/mark_violin.md)
  dodges its groups by default (`position = "dodge"`), as ggplot2’s
  `geom_violin()` does.

- [`position_dodge()`](https://r-vellum.github.io/vellumplot/reference/position.md)
  and
  [`position_dodge2()`](https://r-vellum.github.io/vellumplot/reference/position.md)
  without a `width` leave points, text, labels and ranges in place with
  a warning, as in ggplot2; an error bar or crossbar splits its own
  width instead of 90% of the band.
  [`position_dodge2()`](https://r-vellum.github.io/vellumplot/reference/position.md)
  gains `width`.

- [`position_nudge()`](https://r-vellum.github.io/vellumplot/reference/position.md)
  shifts a mark’s whole x and y families (`xmin`, `xend`, …), as ggplot2
  does.

- Secondary axes draw tick marks, using the axis’s `axis.ticks` element.

- Long axis titles, composition titles, subtitles and captions, and cell
  titles wrap to their room; one that does not fit even wrapped is left
  out with the overrun warning.

- A long
  [`md()`](https://r-vellum.github.io/vellumplot/reference/vl_md.md)
  title, subtitle or caption wraps by its rich runs, keeping each run’s
  style; CJK text breaks between characters, as does a word longer than
  the line.

- A legend with more keys than its page has room for splits into columns
  (beside the panels) or rows (above or below) and is left out with the
  overrun warning when it still does not fit, including when its key
  columns would take more than two thirds of the width.

- A legend above or below the panels wraps its guides into rows, and one
  beside them wraps into columns that keep clear of the title bands.

- Legends that do not fit are left out with the overrun warning in
  aligned compositions (per cell, and the collected legend in the drop
  order) and in independent compositions, instead of squeezing the
  cells.

- In an independent composition with a collected legend beside its
  cells, identical cells get identical panels.

- `legend.justification` places a legend vertically beside the panels
  and horizontally above or below them; it was always centred.

- Rotated x and y tick labels hang from the ticks, as unrotated labels
  do.

- Unturned tick labels that collide thin by the overlap rule at any
  panel size. A secondary axis whose labels all thin away keeps its
  title.

- An independent composition counts nested-composition cells, measured
  without the legends they give up, when deciding whether to drop its
  title, subtitle and caption.

- An aspect-locked panel
  ([`coord_fixed()`](https://r-vellum.github.io/vellumplot/reference/coord_cartesian.md),
  a map, `aspect.ratio`) gives up the rows around it when squeezed, but
  not labels that would barely grow it, and warns once when it has
  almost no room.

- On a small polar panel the angle labels pull in to stay inside the
  panel, only when they need to; radius labels thin by the overlap rule.

- The secondary y axis of a
  [`facet_wrap()`](https://r-vellum.github.io/vellumplot/reference/facet_wrap.md)
  row with an empty last column is drawn beside the row’s last panel.

- Graph keys no longer contain U+0001, which XML does not allow: edge
  keys join their parts with U+241E. Hosts matching the old separator
  must update.

- Composition cells use one key prefix, `"cell-<k>"`, in every layout,
  also in the provenance `panel` column and repel label names; hosts
  matching `subplot-` must match `cell-`.

- [`inset()`](https://r-vellum.github.io/vellumplot/reference/inset.md)
  plots and plots drawn as marks scope their mark keys
  (`"cell-<k>:inset-<j>:"`, `"mark-<m>:"`) and carry the unscoped key as
  their `join`.

- Viewports in compositions are scoped by cell, inset, nested
  composition or host mark: panels, strips, axes, plot frames, legends,
  marginals and the inset viewport itself (`"cell-2-strip-1-1"`,
  `"comp-<n>-legend"`). A lone plot keeps the unscoped names, except the
  inside-legend anchor below.

- Code that looks up composition or inset viewports (SVG
  `data-vellum-panel`, `scene_model()`’s `panels`,
  [`vellum::why_size()`](https://r-vellum.github.io/vellum/reference/vellum-deprecated.html),
  [`vellum::node_names()`](https://r-vellum.github.io/vellum/reference/vellum-deprecated.html))
  must use the scoped names: `"inset-1"` is now `"cell-1-inset-1"`, its
  panels `"cell-1-inset-1-panel-1-1"`.

- The inside-legend anchor viewport is `"legend-inside-anchor"` in every
  plot, lone plots included. Update vellumwidget along with these
  renames, for scoped plot backgrounds and legends.

- A free facet scale’s axes are named per panel
  (`"axis-y-<row>-<col>"`).

- Each sparkline in a
  [`vtable()`](https://r-vellum.github.io/vellumplot/reference/vtable.md)
  is drawn as its own cell, with scoped viewport names and mark keys.

- Newly aligned faceted cells draw into the shared grid: they have no
  `cell-<k>-plot` or `cell-<k>-plot-background` viewport, and their axis
  viewports are numbered by the grid (`cell-1-axis-y-7`, not `-2`).

- [`hconcat()`](https://r-vellum.github.io/vellumplot/reference/concat.md)
  and
  [`vconcat()`](https://r-vellum.github.io/vellumplot/reference/concat.md)
  error on other
  [`concat()`](https://r-vellum.github.io/vellumplot/reference/concat.md)
  arguments (`ncol`, `nrow`, the other axis’s weights), on non-plots in
  `...` and on invalid weights.

- A bar, cross-bar or tile whose drawn edge reaches past a continuous
  limit is removed with the warning, as in ggplot2. A dodged element
  censored after the stat leaves its neighbours in their slots.

- [`position_dodge2()`](https://r-vellum.github.io/vellumplot/reference/position.md)
  takes ggplot2’s arguments in ggplot2’s order (`width`, `preserve`,
  `padding`, `reverse`): `position_dodge2(0.2)` now sets the width, not
  the padding.

### New features

- [`position_dodge2()`](https://r-vellum.github.io/vellumplot/reference/position.md)
  gains `preserve` and `reverse`, and
  [`position_stack()`](https://r-vellum.github.io/vellumplot/reference/position.md)
  and
  [`position_fill()`](https://r-vellum.github.io/vellumplot/reference/position.md)
  gain `reverse`, as in ggplot2.

- [`mark_boxplot()`](https://r-vellum.github.io/vellumplot/reference/mark_boxplot.md)
  gains `varwidth`, sizing boxes by the square root of n.

- [`facet_grid()`](https://r-vellum.github.io/vellumplot/reference/facet_wrap.md)
  gains `space`, sizing panels by their scale ranges.

- [`mark_histogram()`](https://r-vellum.github.io/vellumplot/reference/mark_histogram.md)
  and
  [`mark_freqpoly()`](https://r-vellum.github.io/vellumplot/reference/mark_histogram.md)
  draw horizontally when `y` is mapped, and
  [`mark_bar()`](https://r-vellum.github.io/vellumplot/reference/mark_point.md)
  when `y` holds the categories (with no `x` or a numeric `x`), as in
  ggplot2. Both gain `orientation`.

- [`mark_text()`](https://r-vellum.github.io/vellumplot/reference/mark_text.md)
  and
  [`mark_label()`](https://r-vellum.github.io/vellumplot/reference/mark_text.md)
  accept `stat = "count"`, so `label = after_stat(count)` labels bars.

- [`guide_coloursteps()`](https://r-vellum.github.io/vellumplot/reference/guides.md)
  and
  [`guide_bins()`](https://r-vellum.github.io/vellumplot/reference/guide_bins.md)
  typeset plotmath labels from a labelling function such as
  [`scales::label_math()`](https://scales.r-lib.org/reference/label_parse.html).

- [`mark_density()`](https://r-vellum.github.io/vellumplot/reference/mark_tile.md)
  gains `bw`, a number or a bandwidth rule name.

- `weight` weights
  [`mark_bin2d()`](https://r-vellum.github.io/vellumplot/reference/mark_tile.md),
  [`mark_hex()`](https://r-vellum.github.io/vellumplot/reference/mark_tile.md),
  [`mark_smooth()`](https://r-vellum.github.io/vellumplot/reference/mark_histogram.md),
  [`mark_quantile()`](https://r-vellum.github.io/vellumplot/reference/mark_quantile.md),
  [`mark_ecdf()`](https://r-vellum.github.io/vellumplot/reference/mark_ecdf.md),
  [`mark_count()`](https://r-vellum.github.io/vellumplot/reference/mark_count.md)
  and
  [`mark_boxplot()`](https://r-vellum.github.io/vellumplot/reference/mark_boxplot.md).
  A layer given a `weight` it does not use warns.

- [`plot_lint()`](https://r-vellum.github.io/vellumplot/reference/plot_lint.md)
  reports the grammar rules on compositions and tables, naming the cell
  in each finding’s node
  ([\#147](https://github.com/r-vellum/vellumplot/issues/147)).

- Faceted plots align in a composition when their panel grids line up.

- [`scale_size()`](https://r-vellum.github.io/vellumplot/reference/scale_size.md),
  [`scale_size_area()`](https://r-vellum.github.io/vellumplot/reference/scale_size.md),
  [`scale_radius()`](https://r-vellum.github.io/vellumplot/reference/scale_size.md),
  [`scale_alpha()`](https://r-vellum.github.io/vellumplot/reference/scale_alpha.md)
  and
  [`scale_linewidth()`](https://r-vellum.github.io/vellumplot/reference/scale_linewidth.md)
  gain `labels`.

- The binned colour scales and
  [`scale_size_binned()`](https://r-vellum.github.io/vellumplot/reference/scale_size.md)
  accept a labelling function for `labels`.

- `labels` on continuous position and colour scales accepts a labelling
  function such as
  [`scales::label_percent()`](https://scales.r-lib.org/reference/label_percent.html),
  as in ggplot2.

- `mark_ribbon(y =, xmin =, xmax =)` draws a horizontal ribbon, set by
  the range or the new `orientation` argument.

- [`hconcat()`](https://r-vellum.github.io/vellumplot/reference/concat.md)
  takes `widths` and
  [`vconcat()`](https://r-vellum.github.io/vellumplot/reference/concat.md)
  takes `heights`; both take `width`, `height` and `dpi`.

- [`scale_linewidth()`](https://r-vellum.github.io/vellumplot/reference/scale_linewidth.md)
  gains `oob`.

### Minor improvements and fixes

- [`position_dodge2()`](https://r-vellum.github.io/vellumplot/reference/position.md)
  dodges elements whose extents overlap, as ggplot2 does, not only those
  at the same x.

- A violin with `position = "identity"` is no longer dodged and padded:
  grouped violins overlap at full width, as in ggplot2.

- A category whose every row is missing a value keeps its slot on a
  discrete axis, as in ggplot2.

- [`scale_x_reverse()`](https://r-vellum.github.io/vellumplot/reference/scale_x_continuous.md)
  and
  [`scale_y_reverse()`](https://r-vellum.github.io/vellumplot/reference/scale_x_continuous.md)
  reverse the axis for descending `limits` too, as ggplot2 does.

- [`mark_count()`](https://r-vellum.github.io/vellumplot/reference/mark_count.md)
  without `x` or `y` errors naming the missing aesthetic.

- The “Removed n rows” warning for missing values reads “missing values
  or values outside the scale range”, as ggplot2’s does.

- A line or step drops a missing linewidth at either end of a series,
  and a segment a missing linewidth, with the “Removed n rows” warning.

- Histogram and frequency polygon binning is faster
  ([\#4](https://github.com/r-vellum/vellumplot/issues/4)).

- A plot that leaves out rows to fit its box is laid out once more
  instead of once per row, and text is measured once per compile.

- Plots with long or wrapped tick labels compile faster: text sizes are
  cached for the length of one compile.

- Partial limits on a reversed or transformed axis are filled in
  transformed space, as in ggplot2:
  `scale_x_reverse(limits = c(40, NA))` reaches down to the smallest
  value and the axis is drawn reversed.

- [`mark_dotplot()`](https://r-vellum.github.io/vellumplot/reference/mark_violin.md)’s
  default bin width and
  [`mark_hex()`](https://r-vellum.github.io/vellumplot/reference/mark_tile.md)’s
  cell size come from the panel’s scale range, as in ggplot2, not the
  layer’s own data range.

- A marginal histogram (`add_marginal(type = "histogram")`) bins over
  the panel’s scale range, so its bins line up with the panel’s axis.

- A bar, tile or rect with a missing bound is left out instead of being
  written to the SVG with `NaN` coordinates.

- The overrun warning of a composition with insets or plots drawn as
  marks lists each box’s left-out rows together.

- The overrun warning says “Not enough height” when y tick labels thin
  away and “Not enough width” when x tick labels do.

- A polar inset whose box leaves its panel no room warns and leaves out
  its angle and radius labels instead of drawing an empty box.

- An aligned composition’s
  [`facet_wrap()`](https://r-vellum.github.io/vellumplot/reference/facet_wrap.md)
  cell draws the axis under an incomplete column’s last panel at the
  merged x-label row’s height.

- A histogram or frequency polygon on a transformed count axis
  ([`scale_y_log10()`](https://r-vellum.github.io/vellumplot/reference/scale_x_continuous.md),
  [`scale_y_sqrt()`](https://r-vellum.github.io/vellumplot/reference/scale_x_continuous.md))
  draws instead of failing.

- Text set with `element_text(lineheight = )` is measured at that line
  pitch, so multi-line strips and titles get bands that fit their lines.

- A manual palette or labels named by level keep their names through
  [`as_spec()`](https://r-vellum.github.io/vellumplot/reference/as_spec.md)
  and
  [`spec_to_json()`](https://r-vellum.github.io/vellumplot/reference/spec_to_json.md),
  so
  [`from_spec()`](https://r-vellum.github.io/vellumplot/reference/as_spec.md)
  restores the same plot;
  [`spec_to_vegalite()`](https://r-vellum.github.io/vellumplot/reference/spec_to_vegalite.md)
  writes a named palette’s levels as the scale domain.

- [`pattern_hatch()`](https://r-vellum.github.io/vellumplot/reference/pattern_hatch.md)
  is a constant fill like the other pattern constructors, so
  `mark_bar(fill = pattern_hatch())` paints every bar with the hatch.

- [`mark_histogram()`](https://r-vellum.github.io/vellumplot/reference/mark_histogram.md)
  and
  [`mark_freqpoly()`](https://r-vellum.github.io/vellumplot/reference/mark_histogram.md)
  with `bins` and a `boundary` on a range end make bins of width range /
  `bins`, as ggplot2 does, and detect a range too narrow to split with
  [`scales::zero_range()`](https://scales.r-lib.org/reference/zero_range.html).

- On an interactive plot, marks of a binned colour or fill scale carry
  the legend key of their class, so hovering, hiding or isolating a
  binned legend key in vellumwidget reaches them; a discrete fill legend
  beside a binned colour legend keys `fill:<level>`
  ([\#26](https://github.com/r-vellum/vellumplot/issues/26)).

- [`as_spec()`](https://r-vellum.github.io/vellumplot/reference/as_spec.md),
  [`spec_to_json()`](https://r-vellum.github.io/vellumplot/reference/spec_to_json.md)
  and
  [`from_spec()`](https://r-vellum.github.io/vellumplot/reference/as_spec.md)
  round-trip pattern fills built with the `pattern_*()` constructors, as
  a constant `fill` or in `scale_pattern(values =)`;
  [`spec_to_vegalite()`](https://r-vellum.github.io/vellumplot/reference/spec_to_vegalite.md)
  drops them with a note.

- Stacked or dodged text, labels and points along a discrete `y` stack
  along x and dodge along y, as in ggplot2, as does
  [`position_jitterdodge()`](https://r-vellum.github.io/vellumplot/reference/position.md);
  [`mark_crossbar()`](https://r-vellum.github.io/vellumplot/reference/mark_boxplot.md)
  with only `xmin`/`xmax` draws horizontal boxes.

- A histogram or frequency polygon on
  [`scale_x_reverse()`](https://r-vellum.github.io/vellumplot/reference/scale_x_continuous.md)
  bins on the reversed axis, so `center`, `boundary` and `bins` give
  ggplot2’s edges.

- `labels = waiver()` on any scale gives the default labels; on
  [`dup_axis()`](https://r-vellum.github.io/vellumplot/reference/sec_axis.md)
  it formats the breaks afresh, while omitting `labels` repeats the
  primary’s.

- The plain-text reading of plotmath (alt text, tooltips, widget
  payload) keeps common functions and symbols: `sqrt(x)` reads “√x”,
  `hat(beta)` “β̂”, `degree*C` “°C”, `x %+-% y` “x ± y”.

- A horizontal
  [`guide_coloursteps()`](https://r-vellum.github.io/vellumplot/reference/guides.md)
  centres its end labels on the bar ends and drops labels that would
  overlap on a short `barwidth`.

- A complete theme on a sparkline (`theme_bw(vsparkline(x))`) keeps the
  sparkline’s own margin.

- The error for a secondary axis under an unsupported coord names that
  coord and says that
  [`coord_cartesian()`](https://r-vellum.github.io/vellumplot/reference/coord_cartesian.md)
  and
  [`coord_fixed()`](https://r-vellum.github.io/vellumplot/reference/coord_cartesian.md)
  take one.

- Under
  [`theme_sketch()`](https://r-vellum.github.io/vellumplot/reference/theme_sketch.md)
  the top and right marginals of
  [`add_marginal()`](https://r-vellum.github.io/vellumplot/reference/add_marginal.md)
  draw with different seeds.

- Degenerate stats and transforms give one message per cause, and a
  value that overflows the scale transform says it “maps to infinity”
  instead of aborting on an invalid range.

- [`after_stat()`](https://r-vellum.github.io/vellumplot/reference/after_stat.md)
  in `tooltip`, `data_id`, `hover_group`, `hover_color` or
  `selected_color` is evaluated against the stat’s output; box plots,
  violins, ridgelines and half-eyes say they do not support it yet.

- A plot too narrow for its panels leaves out its secondary y axis,
  y-axis title, y tick labels and side legends until the panels are 5 mm
  wide, with one warning; a plot too short also leaves out legends above
  or below.

- A composition laid out cell by cell that is too short leaves out its
  own caption, subtitle and title before its cells’ rows.

- Tick labels thinned on a squeezed panel stay beside their panel,
  secondary axis labels thin like primary ones, and an axis with no
  label that fits gives up its label row with a warning.

- A collected composition legend taller than the room beside the cells
  wraps into more columns instead of running off the figure.

- A composition cell with
  [`add_marginal()`](https://r-vellum.github.io/vellumplot/reference/add_marginal.md)
  wraps long x tick labels as the plot does on its own.

- In a
  [`facet_wrap()`](https://r-vellum.github.io/vellumplot/reference/facet_wrap.md)
  whose last row is not full, a column that ends early draws its x axis
  under its last panel.

- The warning for an inset, a plot drawn as a mark or a sparkline that
  left out rows names which box and how to make room.

- A
  [`coord_fixed()`](https://r-vellum.github.io/vellumplot/reference/coord_cartesian.md)
  inset whose axes and titles outgrow its box shrinks the box to them
  and leaves out tick labels the panel cannot show.

- An inset, a plot drawn as a mark and a table’s sparklines are laid out
  on their own box, leaving out (with a warning) what does not fit.

- [`add_marginal()`](https://r-vellum.github.io/vellumplot/reference/add_marginal.md)
  draws in an aligned composition, with the marginal row and column as
  tracks of the shared grid.

- An independent composition that collects legends also collects a
  faceted cell’s own collected legend and a single-panel cell’s
  `guide_legend(position = "panel")` legend.

- An aligned composition cell draws
  [`coord_trans()`](https://r-vellum.github.io/vellumplot/reference/coord_trans.md),
  [`theme_sketch()`](https://r-vellum.github.io/vellumplot/reference/theme_sketch.md),
  [`set_mask()`](https://r-vellum.github.io/vellumplot/reference/clip.md)
  /
  [`clip_to()`](https://r-vellum.github.io/vellumplot/reference/clip.md)
  and plots drawn as marks as a lone plot does, and centres a legend on
  its panel and top marginal.

- A composition with a top marginal and a secondary x axis in one row
  (or a right marginal and secondary y axis in one column) uses the
  cell-by-cell layout.

- [`add_marginal()`](https://r-vellum.github.io/vellumplot/reference/add_marginal.md)
  curves and bars carry no keys, tooltips or other element metadata, and
  take their own hand-drawn seed under
  [`theme_sketch()`](https://r-vellum.github.io/vellumplot/reference/theme_sketch.md).

- A secondary axis on a map
  ([`coord_sf()`](https://r-vellum.github.io/vellumplot/reference/coord_sf.md)
  or an sf layer) is an error, as under
  [`coord_flip()`](https://r-vellum.github.io/vellumplot/reference/coord_cartesian.md)
  and
  [`coord_polar()`](https://r-vellum.github.io/vellumplot/reference/coord_polar.md).

- Compiling a plot, composition or table restores the per-plot draw
  state afterwards.

- A plot compiled during another compile (from a `labels` function or
  custom stat) keeps its own state, provenance and warnings, and a plot
  drawn as a mark no longer inherits its host layer’s state.

- [`mark_histogram()`](https://r-vellum.github.io/vellumplot/reference/mark_histogram.md),
  [`mark_freqpoly()`](https://r-vellum.github.io/vellumplot/reference/mark_histogram.md),
  [`mark_bar()`](https://r-vellum.github.io/vellumplot/reference/mark_point.md)’s
  count and
  [`mark_density()`](https://r-vellum.github.io/vellumplot/reference/mark_tile.md)
  respect `weight`, as in ggplot2.

- Rows outside a histogram’s explicit `breaks` join the “Removed n rows”
  warning and
  [`spec_diagnose()`](https://r-vellum.github.io/vellumplot/reference/spec_diagnose.md)’s
  `stat` column.

- A stat’s non-finite-rows warning joins its layer’s one “Removed n
  rows” warning, summed over facet panels, and names the layer.

- An axis with no range to train is one unit wide in transform space, so
  an empty log or sqrt axis draws an empty panel instead of aborting.

- Lines, paths, steps and areas remove rows outside a discrete axis’s
  `limits` as points and bars do, with the “Removed n rows” warning.

- Plotmath scale labels (from
  [`scales::label_math()`](https://scales.r-lib.org/reference/label_parse.html),
  a labelling function returning expressions, or an
  [`expression()`](https://rdrr.io/r/base/expression.html) vector) are
  typeset as math.

- Binned class labels avoid scientific notation for round numbers and
  label explicit `breaks` exactly.

- A missing (`NA`) entry in `labels` is drawn blank, as in ggplot2.

- A composition nested in another is laid out on its cell’s size, so its
  labels wrap and thin and its panels do not collapse.

- Wrapped x tick labels take at most half of the plot’s height; beyond
  that they stay on one line and thin.

- A plot whose fixed rows leave its panels under 5 mm gives up optional
  rows (caption, subtitle, title, secondary x axis, x-axis title, x tick
  labels) with one warning; compositions and animations do the same.

- Aligned compositions draw their cells’ secondary axes and titles, and
  give them up before the cells’ x-axis titles when too short.

- A secondary x axis whose long end label wraps no longer shrinks the
  panels, and its label row is no longer sized for the primary axis’s
  `guide_axis(angle =)`.

- [`vsparkline()`](https://r-vellum.github.io/vellumplot/reference/vsparkline.md)
  keeps its axes blank under any full theme, such as
  [`theme_bw()`](https://r-vellum.github.io/vellumplot/reference/theme_gray.md);
  the theme still sets colours, grid and background.

- A nested composition that collects its legend, including a single-plot
  one such as an
  [`inset()`](https://r-vellum.github.io/vellumplot/reference/inset.md)
  over one plot, hands it to an enclosing collecting composition instead
  of drawing it twice, as patchwork does.

- [`interaction_model()`](https://r-vellum.github.io/vellumplot/reference/interaction_model.md)
  errors when one selection name is declared with different types or
  options in different cells or insets, naming both; repeated identical
  declarations give one record.

- [`spec_diagnose()`](https://r-vellum.github.io/vellumplot/reference/spec_diagnose.md)
  counts rows outside a position scale’s limits that the scale keeps
  under `oob` rather than `limits`, matching the “Removed n rows”
  warning.

- Statistical layers (histogram, density, frequency polygon, ECDF,
  smooth, hex) give the “Removed n rows” warning for the rows
  [`spec_diagnose()`](https://r-vellum.github.io/vellumplot/reference/spec_diagnose.md)
  counts, name their own constructor, and no longer leak “NaNs
  produced”.

- Long x tick labels wrap only where neighbours actually overlap, keep a
  gap between wrapped labels, and wrap on secondary axes and in aligned
  composition cells; a cell laid out on its own uses its cell’s size.

- Tick labels on a panel squeezed far too small for them thin by the
  overlap rule instead of piling up, also in aligned composition cells.

- The collected legend of a composition laid out cell by cell sits
  `panel.spacing` from the cells, as in the aligned layout.

- A composition’s collected legend merges only identical guides
  (aesthetic, title, breaks, labels, palette, key glyph, and limits for
  continuous guides), as patchwork does; collecting two different
  legends no longer fails in the cell-by-cell layout.

- Wrapped x tick labels hang from the panel edge and no longer run into
  the axis title.

- A plain facet strip label wider than its strip wraps to the strip’s
  width and the strip grows to fit, unless `strip.clip = "off"` or the
  strips would take more than a quarter of the plot’s height.

- [`plot_alt()`](https://r-vellum.github.io/vellumplot/reference/plot_alt.md)
  and the SVG description use a guide’s own title when one is set.

- Rows a position transform cannot map, or that a censoring `oob` turns
  into a gap in a line, count in the “Removed n rows” warning, as
  [`spec_diagnose()`](https://r-vellum.github.io/vellumplot/reference/spec_diagnose.md)
  counts them.

- [`spec_to_json()`](https://r-vellum.github.io/vellumplot/reference/spec_to_json.md)
  gives the same clear message for a rich or expression scale name,
  guide title or break label as it does for
  [`labs()`](https://r-vellum.github.io/vellumplot/reference/labs.md).

- In HTML output, the chunk options `fig-width`, `fig-height`, `fig-asp`
  and `out-width` size a plot or composition that was not given a size,
  and `fig-width` caps its display width.

- A nested composition next to a figure title, caption or collected
  legend band drops its outer margin on that side, as plot cells do.

- A keyed line, path or polygon drawn from several rows lists its rows’
  keys in `row_keys` (and `row_joins`) and gets a series key of its own;
  update vellumwidget along with this.

- An axis no layer maps directly is titled by its mapped range (`xmin`,
  `ymin`), as in ggplot2, and an inconsistent ribbon is an error.

- [`mark_line()`](https://r-vellum.github.io/vellumplot/reference/mark_point.md),
  [`mark_path()`](https://r-vellum.github.io/vellumplot/reference/mark_polygon.md)
  and
  [`mark_step()`](https://r-vellum.github.io/vellumplot/reference/mark_area.md)
  count a missing value in their “Removed n rows” warning, and a path’s
  warning names
  [`mark_path()`](https://r-vellum.github.io/vellumplot/reference/mark_polygon.md).

- A scale name or guide title given as a plotmath
  [`expression()`](https://rdrr.io/r/base/expression.html) or quoted
  call is typeset as math, as in
  [`labs()`](https://r-vellum.github.io/vellumplot/reference/labs.md).

- The alt text and the SVG’s `<title>`/`<desc>` read
  [`tex()`](https://r-vellum.github.io/vellumplot/reference/vl_tex.md),
  [`plotmath()`](https://r-vellum.github.io/vellumplot/reference/vl_tex.md)
  and inline
  [`md()`](https://r-vellum.github.io/vellumplot/reference/vl_md.md)
  math as plain text with Unicode symbols instead of TeX source.

- A plot of reference rules alone, such as `mark_rule(x = col)`, draws
  over an empty cross axis instead of failing with “No layer maps y”.

- A wrapped discrete x tick label hyphenates a word wider than its share
  of the panel across up to three lines instead of running into its
  neighbour.

- An area or ribbon leaves a gap at a missing value, as a line does; in
  a stack the groups above keep their place, and the rows count once in
  the “Removed n rows” warning.

- A composition that can’t be aligned (faceted, polar, sf or
  fixed-aspect cells, a `design`, insets or nested compositions) draws
  its title, subtitle, caption and `tag_levels` tags and collects
  identical legends.

- An aligned composition’s collected legend keys its swatches when a
  cell is interactive, so vellumwidget can highlight a series from it.

- Aligned compositions no longer stretch fixed-aspect plots
  ([`coord_fixed()`](https://r-vellum.github.io/vellumplot/reference/coord_cartesian.md),
  a theme `aspect.ratio`,
  [`vvenn()`](https://r-vellum.github.io/vellumplot/reference/vvenn.md));
  such cells keep their aspect.

- [`spec_diagnose()`](https://r-vellum.github.io/vellumplot/reference/spec_diagnose.md)
  counts points and text dropped for a missing or censored size,
  matching the “Removed n rows” warning, and a layer repeated in every
  panel counts each row once.

- [`animate()`](https://r-vellum.github.io/vellumplot/reference/animate.md)
  gives the “Removed n rows” warning once per layer, counting the whole
  animation including rows that are in no frame.

- The room reserved for end tick labels fits wrapped x labels instead of
  coming out up to a few millimetres too wide on either side.

- [`vvenn()`](https://r-vellum.github.io/vellumplot/reference/vvenn.md)
  wraps or shrinks long set names to keep them inside the plot box.

- `mark_rule(x = 0)` draws a vertical line: `x` or `y` on a rule is read
  as `xintercept` / `yintercept`, also from
  [`from_spec()`](https://r-vellum.github.io/vellumplot/reference/as_spec.md)
  and Vega-Lite rules.

- [`animate()`](https://r-vellum.github.io/vellumplot/reference/animate.md)’s
  hint to give marks a `data_id` fires for ungrouped layers whose row
  count changes, and no longer fires for groups present in only one
  state.

- [`vchord()`](https://r-vellum.github.io/vellumplot/reference/vchord.md)
  scales its ring, ribbons and labels to the panel it is drawn in,
  shrinking the label font if needed.

- A wrapped tick label at the end of an axis reserves half its widest
  line beyond the end break, not half its wrap width.

- `guide_axis(minor.ticks = TRUE, cap = "both")` caps the axis line at
  the outermost tick, major or minor, as ggplot2 does.

- [`labs()`](https://r-vellum.github.io/vellumplot/reference/labs.md)
  typesets a plotmath expression (`labs(x = expression(alpha^2))`) as
  math, as in ggplot2; alt text reads it as plain text.

- vellumplot requires vellum 0.18.0 or later, the first release that
  writes PowerPoint.

- A selection declared on an
  [`inset()`](https://r-vellum.github.io/vellumplot/reference/inset.md)
  plot reaches the composition’s interaction model under the inset’s
  scope.

- A plot with a selection, filter, scale bind or
  [`condition()`](https://r-vellum.github.io/vellumplot/reference/condition.md)
  but no `data_id` or `tooltip` keys its legend swatches, so legend
  clicks work in vellumwidget.

- Rows outside a discrete position scale’s `limits` are removed with the
  “Removed n rows” warning before the stat and before other scales
  train, and
  [`spec_diagnose()`](https://r-vellum.github.io/vellumplot/reference/spec_diagnose.md)
  counts them under `limits`.

### Documentation

- [`?facet_wrap`](https://r-vellum.github.io/vellumplot/reference/facet_wrap.md)
  and
  [`?guide_axis`](https://r-vellum.github.io/vellumplot/reference/guide_axis.md)
  explain that long strip and tick labels wrap to the width the plot is
  compiled at.

- [`?vtable`](https://r-vellum.github.io/vellumplot/reference/vtable.md)
  no longer says a table can go into a composition.

- The default `"grey40"` edge colour of
  [`mark_edges()`](https://r-vellum.github.io/vellumplot/reference/mark_graph.md)
  and
  [`mark_edge_bundle()`](https://r-vellum.github.io/vellumplot/reference/mark_graph.md)
  is documented.

- The interactivity article explains inset key scopes and legend swatch
  keys.

- [`?sec_axis`](https://r-vellum.github.io/vellumplot/reference/sec_axis.md)
  no longer mentions the removed `|` and `/` composition operators.

- The articles cover more of the package: font weights and
  [`element_geom()`](https://r-vellum.github.io/vellumplot/reference/element_geom.md),
  histogram binning and newer statistical marks, free-form marks and
  missing values, newer guides and scales, and rich-label alt text.

- The animation article is brought up to date (faceting, mark matching,
  reveals, frame variables, pauses, posters and output formats).

- The facets and composition article covers composition tags, strip
  clipping and `inset(align_to =)`, and its examples render cleanly.

- Get started has a “Saving to PowerPoint” section,
  [`?render_plot`](https://r-vellum.github.io/vellumplot/reference/render_plot.md)
  lists `.pptx` with an example, and the README lists the newer
  features.

- [`?mark_polygon`](https://r-vellum.github.io/vellumplot/reference/mark_polygon.md)
  gives the default fill as derived from the theme’s
  [`element_geom()`](https://r-vellum.github.io/vellumplot/reference/element_geom.md).

## vellumplot 0.25.1

- A row whose `size` is missing is left out and counted in the layer’s
  “Removed n rows” warning, as in ggplot2, instead of being drawn at a
  `NaN` size, which crashed R in PDF output. This covers points, point
  ranges, nodes, the text marks and point features of
  [`mark_sf()`](https://r-vellum.github.io/vellumplot/reference/mark_sf.md).

- A graph node with a missing size no longer hides every edge.

- A continuous size legend no longer shows an “NA” key; a discrete size
  scale keeps it when `na.value` gives those rows a size.

## vellumplot 0.25.0

### New features

- `theme(strip.clip =)` sets whether facet strip text is clipped to its
  strip (`"inherit"`, `"on"` or `"off"`, as in ggplot2).

### Minor improvements and fixes

- Facet strip text is clipped to its strip, as in ggplot2, instead of
  running into the next panel; use `labeller = label_wrap_gen()` to wrap
  long labels.

- End tick labels that hang past the panel get room when the plot margin
  cannot hold them, so `plot.margin = 0` no longer cuts them at the page
  edge. Spacers on opposite sides are solved together.

- Aligned compositions that fill the page give the cells on their edges
  the same room.

- A composition’s auto-tags (`compose_annotation(tag_levels =)`) take a
  band above each row of cells and honour the `plot.tag` element’s
  `angle`.

- Layout measures text in the font the theme draws it in (family, face,
  weight and `cex`), so a wider theme font no longer overflows the
  legend or runs into the axis title.

- Axis gutters measure the widest tick label in the axis font rather
  than the label with the most characters.

- The plot tag and a composition’s title, subtitle and caption reserve
  their rotated extent when their element sets an `angle`.

- Chord, sankey, hierarchy, scale-bar, Venn, compass, graticule and
  significance-bracket labels and
  [`vtable()`](https://r-vellum.github.io/vellumplot/reference/vtable.md)
  cells use the theme’s base text family, face and weight.

- [`vtable()`](https://r-vellum.github.io/vellumplot/reference/vtable.md)
  measures its header row in bold, so a bold header no longer runs past
  its column.

- [`theme()`](https://r-vellum.github.io/vellumplot/reference/theme_gray.md)
  and
  [`set_theme()`](https://r-vellum.github.io/vellumplot/reference/theme_gray.md)
  on a plot with no theme of its own apply the tweak to the default
  theme at draw time, so `options(vellumplot.brand)` set after building
  a plot takes effect. The deferred tweak survives
  [`as_spec()`](https://r-vellum.github.io/vellumplot/reference/as_spec.md).

## vellumplot 0.24.0

### New features

- [`theme_brand()`](https://r-vellum.github.io/vellumplot/reference/theme_brand.md)
  themes a plot from a brand.yml file (Quarto’s `_brand.yml`): colours,
  palette and fonts, built on
  [`theme_minimal()`](https://r-vellum.github.io/vellumplot/reference/theme_gray.md)
  or another `base =`. It reads the brand Quarto resolved for the
  document by default, and `fetch_fonts = TRUE` fetches or registers the
  brand’s fonts.

- `element_text(weight =)` sets a numeric font weight (100 to 900, or a
  name such as `"semi-bold"`); a bold `face` draws at least 700. Needs
  vellum 0.16.0.9001.

- `options(vellumplot.brand = TRUE)` (or a path) applies the brand to
  every plot that has no theme of its own;
  `options(vellumplot.brand.fetch_fonts = TRUE)` fetches missing brand
  fonts for it.

- A composition with no theme of its own takes its page background and
  title bands from its first themed sub-plot, or from the brand.

- [`as_spec()`](https://r-vellum.github.io/vellumplot/reference/as_spec.md)
  warns when a theme’s custom default palette is dropped.

## vellumplot 0.23.1

- [`scale_colour_manual()`](https://r-vellum.github.io/vellumplot/reference/scale_color_continuous.md),
  [`scale_fill_manual()`](https://r-vellum.github.io/vellumplot/reference/scale_color_continuous.md)
  and the other manual scales accept a list of rich labels in
  `labels =`.

## vellumplot 0.23.0

### New features

- Math labels work wherever a plot draws text:
  [`tex()`](https://r-vellum.github.io/vellumplot/reference/vl_tex.md)
  and
  [`plotmath()`](https://r-vellum.github.io/vellumplot/reference/vl_tex.md)
  are re-exported from vellum and
  [`md()`](https://r-vellum.github.io/vellumplot/reference/vl_md.md)
  takes inline math between `$` signs, in
  [`labs()`](https://r-vellum.github.io/vellumplot/reference/labs.md)
  titles, discrete legend `labels =` lists,
  [`mark_text()`](https://r-vellum.github.io/vellumplot/reference/mark_text.md),
  [`mark_label()`](https://r-vellum.github.io/vellumplot/reference/mark_text.md)
  and
  [`annotate()`](https://r-vellum.github.io/vellumplot/reference/annotate.md).

- [`mark_text()`](https://r-vellum.github.io/vellumplot/reference/mark_text.md)
  and
  [`mark_label()`](https://r-vellum.github.io/vellumplot/reference/mark_text.md)
  gain `parse = TRUE` to read labels as plotmath, as in ggplot2.

- [`label_parsed()`](https://r-vellum.github.io/vellumplot/reference/labellers.md)
  typesets facet strips from plotmath values.

### Minor improvements and fixes

- Rich labels in a discrete legend, a mixed list in
  [`mark_text()`](https://r-vellum.github.io/vellumplot/reference/mark_text.md),
  `annotate("text", label = md(...))` and
  [`mark_label()`](https://r-vellum.github.io/vellumplot/reference/mark_text.md)
  draw correctly.

- Alt text, accessible names and legend tooltips use a rich label’s text
  (an [`md()`](https://r-vellum.github.io/vellumplot/reference/vl_md.md)
  label’s words, a
  [`tex()`](https://r-vellum.github.io/vellumplot/reference/vl_tex.md)
  label’s source).

## vellumplot 0.22.1

- Edges stop at the rim of a
  [`mark_node_pie()`](https://r-vellum.github.io/vellumplot/reference/mark_graph.md)
  pie, as they do at a
  [`mark_nodes()`](https://r-vellum.github.io/vellumplot/reference/mark_graph.md)
  marker, so arrowheads into pies show.

- The
  [`inset()`](https://r-vellum.github.io/vellumplot/reference/inset.md)
  examples and the composition article give their insets a larger box.

## vellumplot 0.22.0

### Breaking changes

- A bare name in a mark argument that is not a column and holds a single
  value is a setting, not a mapping:
  `ink <- "red"; mark_point(color = ink)` draws red. `I(x)` forces a
  setting and `.env$x` a mapping; see “Mappings and settings” in
  [`?mark_point`](https://r-vellum.github.io/vellumplot/reference/mark_point.md).

- [`inset()`](https://r-vellum.github.io/vellumplot/reference/inset.md)
  honours `align_to`: the default `"panel"` places the inset within the
  base plot’s panel area, so existing insets move and shrink; pass
  `align_to = "full"` for the old placement.

- [`theme_void()`](https://r-vellum.github.io/vellumplot/reference/theme_gray.md)
  has no plot margin, as in ggplot2; add
  `theme(plot.margin = c(5.5, 5.5, 5.5, 5.5))` for the old look.

### New features

- [`mark_node_pie()`](https://r-vellum.github.io/vellumplot/reference/mark_graph.md)
  wedge colours get a legend and follow the fill scale, and `size` can
  be mapped with a size legend.

- [`inset()`](https://r-vellum.github.io/vellumplot/reference/inset.md)
  gains `shadow =` for a soft drop shadow.

### Minor improvements and fixes

- A fixed-aspect plot placed with
  [`inset()`](https://r-vellum.github.io/vellumplot/reference/inset.md)
  or
  [`vellum::scene_inset()`](https://r-vellum.github.io/vellum/reference/vellum-deprecated.html)
  shrinks its box to the plot’s shape instead of letterboxing inside it.

- `mark_node_text(repel = TRUE)` leader lines stop at the rim of the
  node glyph.

- [`mark_node_pie()`](https://r-vellum.github.io/vellumplot/reference/mark_graph.md)
  draws a single-category node as a whole disc, without a seam.

- [`spec_to_vegalite()`](https://r-vellum.github.io/vellumplot/reference/spec_to_vegalite.md)
  exports `zero: false` for scales whose data leaves zero out and
  exports a layer’s `tooltip`;
  [`spec_from_vegalite()`](https://r-vellum.github.io/vellumplot/reference/spec_to_vegalite.md)
  imports the `tooltip` channel.

- [`guide_bivariate()`](https://r-vellum.github.io/vellumplot/reference/guide_bivariate.md)
  sizes its swatches so x-edge break labels do not overlap.

- A panel’s scale metadata says which gridlines it draws, so a widget
  re-ticking the axes draws the same set.

- [`mark_rule()`](https://r-vellum.github.io/vellumplot/reference/mark_point.md)
  draws under
  [`coord_polar()`](https://r-vellum.github.io/vellumplot/reference/coord_polar.md)
  and
  [`coord_radial()`](https://r-vellum.github.io/vellumplot/reference/coord_polar.md)
  as circles and spokes.

- An aligned composition draws each sub-plot’s own title, subtitle,
  caption and tag.

- An element set with
  [`theme()`](https://r-vellum.github.io/vellumplot/reference/theme_gray.md)
  is drawn even when its parent is blank, as in ggplot2.

- [`animate()`](https://r-vellum.github.io/vellumplot/reference/animate.md)
  no longer suggests a `data_id` for ridgeline and violin layers.

- A secondary axis on a log scale gets log breaks.

## vellumplot 0.21.1

- Point legend keys are no smaller than `theme(legend.key.point.min =)`,
  a radius in mm that defaults to 1, so keys for tiny points stay
  readable.

## vellumplot 0.21.0

### Minor improvements and fixes

- Point legend keys take a point layer’s constant `size`, colour and
  shape and default to the points’ own colour, as in ggplot2.

- Line-type, line-width and alpha legend keys draw in their layer’s
  colour rather than grey.

- ggplot2’s point shapes draw as R draws them: 8 and 11 have their own
  glyphs, 7, 9, 10, 12, 13 and 14 draw both parts, 15-18 and 20 are
  unoutlined and smaller, and each code has R’s size.

- Mapping `shape` to a variable of SVG paths warns and points to the
  literal string or
  [`scale_shape_identity()`](https://r-vellum.github.io/vellumplot/reference/scale_color_identity.md).

- `mark_crossbar(width =)` is in data units with a default of 90% of the
  band, and its middle line is drawn thicker, as in ggplot2.

- Narrow date axes keep short labels (“Jan Jul”) and judge label fit by
  the widths of neighbouring labels.

## vellumplot 0.20.0

### Minor improvements and fixes

- `mark_bar(width =)` and `mark_errorbar(width =)` are in data units, as
  in ggplot2; error bars default to 90% of the band, and dodged bars and
  error bars share the width.

- Bars, tiles and error-bar caps train a continuous axis on their edges,
  so the outer ones are not clipped; `mark_tile(width =, height =)` is
  honoured.

- ggplot2’s numeric point shapes draw as in ggplot2: 0-14 open, 15-20
  solid and 21-25 filled with `fill` inside a `color` outline, in plots
  and legend keys. The variants are also available by name
  (`"circle open"`, …).

- A constant numeric `shape` and numeric codes under
  [`scale_shape_identity()`](https://r-vellum.github.io/vellumplot/reference/scale_color_identity.md)
  draw their marker instead of nothing.

- The discrete size and alpha scales gain `drop =`.

- Date-break fitting reads `guide_axis(angle =, n.dodge =)`, measures
  the panel as the layout does, and keeps at least the first and last
  break.

- [`mark_edge_bundle()`](https://r-vellum.github.io/vellumplot/reference/mark_graph.md)’s
  legend key is a translucent line.

- A flow-map trunk’s default tooltip names the destinations it carries.

## vellumplot 0.19.0

### New features

- [`animate()`](https://r-vellum.github.io/vellumplot/reference/animate.md)
  supports faceted plots with fixed scales; free scales are refused with
  a clear message.

- [`animate()`](https://r-vellum.github.io/vellumplot/reference/animate.md)
  gains `start_pause`, `end_pause` and `rewind`, with gganimate’s
  semantics.

- [`anim_frame()`](https://r-vellum.github.io/vellumplot/reference/anim_frame.md)
  saves one frame of an animation as PNG, SVG or PDF, drawn exactly as
  in the animation.

- Titles, subtitles, captions and
  [`mark_text()`](https://r-vellum.github.io/vellumplot/reference/mark_text.md)
  labels can use frame variables such as `"{round(frame_time)}"`,
  updated on every frame. See *Frame variables* in
  [`?animate`](https://r-vellum.github.io/vellumplot/reference/animate.md).

- [`transition_time()`](https://r-vellum.github.io/vellumplot/reference/transition_time.md)
  accepts `Date` and `POSIXct` times.

- [`anim_save()`](https://r-vellum.github.io/vellumplot/reference/anim_save.md)
  writes `.apng`, and explains how to convert to video or WebP;
  [`render_plot()`](https://r-vellum.github.io/vellumplot/reference/render_plot.md)
  on an animation points to
  [`anim_save()`](https://r-vellum.github.io/vellumplot/reference/anim_save.md).

- [`animate()`](https://r-vellum.github.io/vellumplot/reference/animate.md)
  tells you once when marks without a `data_id` are matched by row order
  within groups whose size changes.

### Minor improvements and fixes

- [`animate()`](https://r-vellum.github.io/vellumplot/reference/animate.md)
  tweens marks by data identity (`data_id`, else group), so reordered
  rows no longer blend and groups present in one state fade in or out.

- [`animate()`](https://r-vellum.github.io/vellumplot/reference/animate.md)
  warns once when adjacent states cannot tween mark for mark, and cuts
  halfway through such a transition.

- [`transition_reveal()`](https://r-vellum.github.io/vellumplot/reference/transition_reveal.md)
  reveals the data along `along` instead of wiping a clip across the
  panel, and no longer draws spikes for multi-series lines.

- Effect underlays
  ([`glow()`](https://r-vellum.github.io/vellumplot/reference/glow.md),
  [`outline()`](https://r-vellum.github.io/vellumplot/reference/outline.md),
  [`shadow()`](https://r-vellum.github.io/vellumplot/reference/shadow.md),
  [`motion()`](https://r-vellum.github.io/vellumplot/reference/motion.md))
  tween with their mark.

- [`transition_time()`](https://r-vellum.github.io/vellumplot/reference/transition_time.md)
  keeps every keyframe’s rows for large integer times.

- `animate(nframes =)` must be a positive whole number.

- Fractional `fps` is written exactly.

- [`outline()`](https://r-vellum.github.io/vellumplot/reference/outline.md),
  [`shadow()`](https://r-vellum.github.io/vellumplot/reference/shadow.md)
  and `glow(color =)` on a multi-series line draw one underlay per
  series.

- `nudge_x` and `nudge_y` follow the data axes under
  [`coord_flip()`](https://r-vellum.github.io/vellumplot/reference/coord_cartesian.md)
  and on reversed axes, as in ggplot2.

- Bars, histograms, tiles and boxplots draw on reversed axes.

- Bars on a continuous x axis are no longer clipped at the ends.

- A constant `if_true` in
  [`condition()`](https://r-vellum.github.io/vellumplot/reference/condition.md)
  is a setting, not a mapping, so it adds no legend.

- Date and date-time axes thin their default breaks to fit, with
  [`pretty()`](https://rdrr.io/r/base/pretty.html)-style labels (“2000”,
  “Jan”).

- Legends drop unused factor levels, as in ggplot2; discrete scales gain
  `drop = FALSE` to keep them.

### Documentation

- The animation example and the
  [`animate()`](https://r-vellum.github.io/vellumplot/reference/animate.md),
  [`ease_aes()`](https://r-vellum.github.io/vellumplot/reference/ease_aes.md)
  and
  [`anim_save()`](https://r-vellum.github.io/vellumplot/reference/anim_save.md)
  examples show visible motion, and
  [`animate()`](https://r-vellum.github.io/vellumplot/reference/animate.md)
  documents when states cut.

## vellumplot 0.18.1

- A line, path or step with a colour constant within each series draws
  each series as one path instead of one segment per vertex pair.

- Two composition cells that condition the same aesthetic on the same
  selection keep their own `if_false` in vellumwidget.

- A per-row `if_false` of a `color` or `fill` condition is passed to the
  host as colours.

## vellumplot 0.18.0

### New features

- An interactive
  [`mark_flow_map()`](https://r-vellum.github.io/vellumplot/reference/mark_graph.md)
  keys its branches, so flows get hover, tooltips and selection in
  vellumwidget.

### Minor improvements and fixes

- Requires vellum (\>= 0.13.0).

- Two layers that condition the same aesthetic on the same selection
  keep their own `if_false` in vellumwidget.

- Legend keys take the layer’s constant alpha, as in ggplot2, for
  filled, point and line marks;
  [`mark_smooth()`](https://r-vellum.github.io/vellumplot/reference/mark_histogram.md)
  keys stay opaque.

- A
  [`mark_flow_map()`](https://r-vellum.github.io/vellumplot/reference/mark_graph.md)
  in a graph faceted by a vertex attribute draws only each panel’s own
  edges.

## vellumplot 0.17.1

- Requires vellum (\>= 0.12.0).

- Faceting and style grouping are faster on large data.

- Interactive marks carry their element meta as columns, so large keyed
  plots build faster.

## vellumplot 0.17.0

### Breaking changes

- Unmapped
  [`mark_area()`](https://r-vellum.github.io/vellumplot/reference/mark_area.md),
  [`mark_ribbon()`](https://r-vellum.github.io/vellumplot/reference/mark_area.md),
  [`mark_density()`](https://r-vellum.github.io/vellumplot/reference/mark_tile.md),
  [`mark_tile()`](https://r-vellum.github.io/vellumplot/reference/mark_tile.md)
  and
  [`mark_raster()`](https://r-vellum.github.io/vellumplot/reference/mark_tile.md)
  fill with ggplot2’s area default (`"grey20"` on a light theme) instead
  of `"grey50"`.

- [`mark_density()`](https://r-vellum.github.io/vellumplot/reference/mark_tile.md)
  draws its fill at `alpha = 0.8` by default.

- `position = "jitterdodge"` jitters as ggplot2’s
  [`position_jitterdodge()`](https://r-vellum.github.io/vellumplot/reference/position.md)
  does, with no vertical jitter by default.

### Minor improvements and fixes

- More built-in colours follow a dark theme’s ink, paper and accent: NA
  keys, sparklines, hierarchies, chord labels, pie borders, leader lines
  and
  [`outline()`](https://r-vellum.github.io/vellumplot/reference/outline.md).
  Their colour arguments default to `NULL`.

- [`mark_hex()`](https://r-vellum.github.io/vellumplot/reference/mark_tile.md)
  without count fill and
  [`vwaffle()`](https://r-vellum.github.io/vellumplot/reference/vwaffle.md)
  cells stay visible on
  [`theme_dark()`](https://r-vellum.github.io/vellumplot/reference/theme_gray.md),
  and colourbar frames follow the theme.

- A composition’s collected legend honours the theme’s
  `legend.position`, as in patchwork.

- Per-panel facet legends above or below the panels are collected into
  one when they would squeeze the panels.

- `position_dodge(preserve = "single")` sizes bars from the whole layer
  across facets, as ggplot2 does.

- A graph faceted by a vertex attribute draws only each panel’s own
  edges, keys nodes and edges per panel, and caps edges at their own
  nodes.

## vellumplot 0.16.0

### Breaking changes

- `position = "dodge"` splits the width at each x among the groups
  present there, with a default dodge width of the bar width, as ggplot2
  does; points dodge too. `position_dodge(preserve = "single")` keeps
  every element one group wide.

- A discrete `alpha`, `size` or `linewidth` mapping groups a layer, as
  in ggplot2.

- Default element keys always name the panel, layer and row
  (`"p1-1:l2:7"`), so default-keyed layers no longer share keys. Give
  layers the same `data_id` to link them on purpose.

### New features

- Themes set the default colours of unmapped marks through
  `theme(geom = element_geom(ink, paper, accent))`, as ggplot2 does, so
  [`theme_cyberpunk()`](https://r-vellum.github.io/vellumplot/reference/theme_gray.md)
  no longer draws black points on its dark panel.

### Minor improvements and fixes

- Each sub-plot of an aligned composition places its legends where its
  guide or `legend.position` asks; collected legends gather from every
  side.

- Per-panel facet legends are collected into the plot’s legend, with a
  message, when they would squeeze the panels.

## vellumplot 0.15.1

- [`annotate()`](https://r-vellum.github.io/vellumplot/reference/annotate.md)
  layers are no longer keyed just because the plot declares a selection,
  which kept vellumwidget’s zoomed canvas working.

- Compiling a big plot is faster.

## vellumplot 0.15.0

### Breaking changes

- Legends of a scale resolved `"independent"` across facets are drawn
  beside each panel; a guide `position` collects them as before.

- A layer is grouped by the interaction of all its discrete `color`,
  `fill`, `pattern`, `linetype` and `shape` mappings, as in ggplot2.

- `scale_*_binned()` bins like ggplot2 by default
  (`style = "extended"`); quantile binning is `style = "quantile"`.
  `scale_*_steps()` is ggplot2’s two-colour binned scale.

- [`scale_size_manual()`](https://r-vellum.github.io/vellumplot/reference/scale_size.md)
  and
  [`scale_alpha_manual()`](https://r-vellum.github.io/vellumplot/reference/scale_alpha.md)
  on a numeric variable error, as in ggplot2.

- `color` and `fill` are separate scales with their own legends, as in
  ggplot2; the legends merge when they show the same title and keys.

- [`mark_contour_filled()`](https://r-vellum.github.io/vellumplot/reference/mark_contour.md)
  and
  [`mark_density_2d_filled()`](https://r-vellum.github.io/vellumplot/reference/mark_density_2d.md)
  draw ggplot2’s lowest band, so the whole grid is painted.

### New features

- Guides gain `position =` (`"right"`, `"left"`, `"top"`, `"bottom"`,
  `"inside"`), as in ggplot2 3.5, so one plot can carry legends on
  several sides.

- The guide position `"panel"` draws a legend beside each facet panel.

- [`guide_bins()`](https://r-vellum.github.io/vellumplot/reference/guide_bins.md)
  draws a binned scale’s legend as ggplot2 does.

- `scale_*_stepsn()` gains `values =`.

- The date, datetime, time and binned position scales take `guide =`.

- vellumwidget enacts
  [`bind_scale()`](https://r-vellum.github.io/vellumplot/reference/bind_scale.md),
  so brushing an overview zooms the bound views.

- [`select_interval()`](https://r-vellum.github.io/vellumplot/reference/select_interval.md)
  gains `bind = "scales"` for linked zoom.

- Composition cells’ panels get unique names and the scale metadata a
  host needs to zoom them.

- [`spec_to_vegalite()`](https://r-vellum.github.io/vellumplot/reference/spec_to_vegalite.md)
  exports free facet scales and
  [`resolve_scale()`](https://r-vellum.github.io/vellumplot/reference/resolve_scale.md),
  and
  [`spec_from_vegalite()`](https://r-vellum.github.io/vellumplot/reference/spec_to_vegalite.md)
  reads a facet’s `resolve.scale`.

### Minor improvements and fixes

- Default element keys no longer coincide with user `data_id`s.

- Element keys no longer collide between faceted cells of a composition.

- An aligned composition keeps the theme’s `plot.margin` around the
  figure.

- ggplot2 plots no longer break when vellumplot is attached after
  ggplot2.

- A merged legend of a filled mark draws its constant outline or fill.

- [`scale_fill_identity()`](https://r-vellum.github.io/vellumplot/reference/scale_color_identity.md)
  declares a fill scale.

- `guide_axis(check.overlap = TRUE)` also thins free facet, fixed-aspect
  and marginal axes.

- Horizontal error bars, line ranges and point ranges dodge along y, as
  in ggplot2.

## vellumplot 0.14.1

- `add_marginal(group = TRUE)` fills each group’s histogram or density
  in its colour again.

## vellumplot 0.14.0

### Breaking changes

- A discrete colour scale honours character `limits`, and its `labels`
  may be a function or a vector named by level.

- Rows censored by a position scale’s `oob` are counted in the “Removed
  n rows” warning and removed before the stat, as in ggplot2.

- On filled marks a `color` given with a `fill` outlines the shapes
  instead of overriding the fill, as in ggplot2.

### New features

- More ggplot2 scale constructors with ggplot2’s argument names: manual
  shape, line-type, size and alpha scales, `scale_*_hue()`, `_grey()`,
  `_ordinal()`, the binned `_steps2()`, `_stepsn()`, `_fermenter()`,
  `_viridis_b()`, size and alpha variants, and
  [`scale_x_log10()`](https://r-vellum.github.io/vellumplot/reference/scale_x_continuous.md),
  `_sqrt()`, `_reverse()`.

- [`guide_axis()`](https://r-vellum.github.io/vellumplot/reference/guide_axis.md)
  staggers (`n.dodge`), rotates (`angle`) and thins (`check.overlap`)
  axis labels and adds minor ticks and `cap`;
  [`guide_axis_logticks()`](https://r-vellum.github.io/vellumplot/reference/guide_axis.md)
  draws log10 ticks.

- [`mark_density_2d()`](https://r-vellum.github.io/vellumplot/reference/mark_density_2d.md)
  and
  [`mark_density_2d_filled()`](https://r-vellum.github.io/vellumplot/reference/mark_density_2d.md)
  draw 2-D density contours and
  [`mark_quantile()`](https://r-vellum.github.io/vellumplot/reference/mark_quantile.md)
  quantile regression lines, as in ggplot2.

- [`mark_rect()`](https://r-vellum.github.io/vellumplot/reference/mark_rect.md),
  [`mark_polygon()`](https://r-vellum.github.io/vellumplot/reference/mark_polygon.md),
  [`mark_path()`](https://r-vellum.github.io/vellumplot/reference/mark_polygon.md),
  [`mark_curve()`](https://r-vellum.github.io/vellumplot/reference/mark_segment.md)
  and
  [`mark_spoke()`](https://r-vellum.github.io/vellumplot/reference/mark_segment.md)
  match ggplot2’s geoms.

- [`mark_errorbar()`](https://r-vellum.github.io/vellumplot/reference/mark_boxplot.md),
  [`mark_linerange()`](https://r-vellum.github.io/vellumplot/reference/mark_boxplot.md),
  [`mark_pointrange()`](https://r-vellum.github.io/vellumplot/reference/mark_boxplot.md),
  [`mark_halfeye()`](https://r-vellum.github.io/vellumplot/reference/mark_halfeye.md)
  and
  [`mark_interval()`](https://r-vellum.github.io/vellumplot/reference/mark_halfeye.md)
  gain `orientation` for horizontal intervals.

- Continuous colour scales gain `limits`, `oob` and `na.value`.

- [`resolve_scale()`](https://r-vellum.github.io/vellumplot/reference/resolve_scale.md)
  accepts non-position scales, giving each facet panel its own scale and
  legend.

### Minor improvements and fixes

- Wrapped x tick labels reserve the height of the label with the most
  lines.

- Each sub-plot of a composition honours its own inside or `"none"`
  legend position.

- Filled contour bands no longer flood the panel, and groups too small
  for a 2-D density are skipped.

- A literal `xend`, `yend`, `xmin`, `xmax`, `ymin` or `ymax` is a
  coordinate again.

- [`as_spec()`](https://r-vellum.github.io/vellumplot/reference/as_spec.md)
  serializes declarative facet labellers.

## vellumplot 0.13.0

### Breaking changes

- A discrete colour scale (`scale_*_manual()`, `scale_*_discrete()`,
  `scale_*_brewer()`, …) on a numeric variable errors, as in ggplot2,
  instead of giving every distinct number its own colour.

- Discrete position axes drop unused factor levels, as ggplot2 does;
  `scale_x_discrete(drop = FALSE)` keeps them.

- `x = Inf` / `-Inf` (and `y`) on a continuous axis sits on the panel
  edge, as in ggplot2, instead of being lost.

- A factor, character or logical mapped to `size` or `alpha` trains a
  discrete scale, as in ggplot2: levels spread over the range, the
  legend shows the levels and merges with a matching colour or shape
  legend ([\#220](https://github.com/r-vellum/vellumplot/issues/220)).

- [`guide_coloursteps()`](https://r-vellum.github.io/vellumplot/reference/guides.md)
  labels each bin boundary in its own precision, so breaks spanning
  orders of magnitude are no longer padded to the smallest.

- The `single_level_scale` and `legend_overflow` lint rules also check
  discrete shape, linetype and pattern scales, and
  `guide_legend(reverse = TRUE)` reverses a pattern legend.

- A discrete `pattern`, `linetype` or `shape` groups a layer when no
  `group`, `color` or `fill` does, so stacks, stats and dodges follow
  it; a pattern-only stack runs in legend order.

- A violin or ridgeline `fill` (or other aesthetic) that varies within a
  shape is dropped with a warning, as in ggplot2, instead of painting
  the first row’s value.

- A stat layer with too few points or no finite values warns and draws
  nothing, grouped or not; before, an ungrouped layer aborted the plot.

- [`mark_count()`](https://r-vellum.github.io/vellumplot/reference/mark_count.md)’s
  `after_stat(prop)` is the share of the point’s group, as in ggplot2’s
  `stat_sum()`, not of the whole layer.

- [`mark_density()`](https://r-vellum.github.io/vellumplot/reference/mark_tile.md)
  evaluates over the layer’s data range, as ggplot2 does, so the axis is
  no longer padded by kernel tails; new `trim = TRUE` ends each group’s
  curve at its own data.

- [`mark_violin()`](https://r-vellum.github.io/vellumplot/reference/mark_violin.md)
  trims each violin to its data by default, as `geom_violin()` does;
  `trim = FALSE` gives the untrimmed outline.

- `mark_hull(expand =)` and `mark_node_hull(expand =)` grow hulls by a
  uniform rounded margin instead of scaling about the centroid;
  [`mark_node_hull()`](https://r-vellum.github.io/vellumplot/reference/mark_graph.md)
  defaults to `expand = 0.04`.

- [`mark_histogram()`](https://r-vellum.github.io/vellumplot/reference/mark_histogram.md)’s
  default `bins = 30` places bins as ggplot2 does, with the outer bins
  centred on the extremes, so counts match `geom_histogram()`.

### New features

- [`mark_histogram()`](https://r-vellum.github.io/vellumplot/reference/mark_histogram.md)
  gains `binwidth`, `breaks`, `boundary`, `center` and `closed` with
  ggplot2’s meaning, computes `ncount` and `ndensity`, and widens the x
  axis to the outer bar edges.

- New
  [`mark_freqpoly()`](https://r-vellum.github.io/vellumplot/reference/mark_histogram.md)
  draws bin counts as a frequency polygon, one line per group, with
  [`mark_histogram()`](https://r-vellum.github.io/vellumplot/reference/mark_histogram.md)’s
  binning arguments.

- [`mark_summary()`](https://r-vellum.github.io/vellumplot/reference/mark_boxplot.md)
  draws point ranges with `fun.data` (`"mean_se"`, `"mean_cl_normal"`,
  `"mean_sdl"`, `"median_hilow"` or a function) or `fun.min` /
  `fun.max`, plus `fun.args`, like `stat_summary()`.

- [`mark_boxplot()`](https://r-vellum.github.io/vellumplot/reference/mark_boxplot.md)
  and
  [`mark_violin()`](https://r-vellum.github.io/vellumplot/reference/mark_violin.md)
  gain `orientation`, inferred as in ggplot2, so a discrete `y` with a
  continuous `x` draws horizontally.

- [`facet_wrap()`](https://r-vellum.github.io/vellumplot/reference/facet_wrap.md)
  and
  [`facet_grid()`](https://r-vellum.github.io/vellumplot/reference/facet_wrap.md)
  take a `labeller`
  ([`label_value()`](https://r-vellum.github.io/vellumplot/reference/labellers.md),
  [`label_both()`](https://r-vellum.github.io/vellumplot/reference/labellers.md),
  [`label_wrap_gen()`](https://r-vellum.github.io/vellumplot/reference/labellers.md),
  [`as_labeller()`](https://r-vellum.github.io/vellumplot/reference/labellers.md),
  a named vector or a function); several facet variables give one strip
  line each.

- [`guide_bivariate()`](https://r-vellum.github.io/vellumplot/reference/guide_bivariate.md)
  labels the swatch edges with the class breaks (`labels = FALSE` turns
  them off) and `rotate = TRUE` turns the grid into a diamond.

- [`scale_x_discrete()`](https://r-vellum.github.io/vellumplot/reference/scale_x_continuous.md)
  and
  [`scale_y_discrete()`](https://r-vellum.github.io/vellumplot/reference/scale_x_continuous.md)
  gain `breaks`, `labels` and `drop`.

- Continuous position, colour,
  [`scale_size()`](https://r-vellum.github.io/vellumplot/reference/scale_size.md)
  and
  [`scale_alpha()`](https://r-vellum.github.io/vellumplot/reference/scale_alpha.md)
  scales gain `oob` (`"censor"`, `"squish"`, `"keep"` or a function such
  as
  [`scales::oob_squish_any()`](https://scales.r-lib.org/reference/oob.html));
  the defaults are unchanged.

- Legends can sit inside the panels with
  `theme(legend.position = "inside", legend.position.inside = c(x, y))`
  or `legend.position = c(x, y)`, with `legend.justification`.

- `coord_cartesian(xlim =, ylim =)` and the other coords’ limits zoom a
  discrete axis in level positions, as in ggplot2.

- [`spec_diagnose()`](https://r-vellum.github.io/vellumplot/reference/spec_diagnose.md)’s
  report gains a `stat` column for rows a stat leaves out and an `oob`
  column for rows outside `limits` but still drawn; limits follow each
  scale’s `oob`. The pre-compile check for a manual or discrete palette
  on a continuous colour variable is now an error
  ([\#208](https://github.com/r-vellum/vellumplot/issues/208)).

- Stat parameters (`bins`, `binwidth`, `adjust`, `span`, `level`,
  `height`, `segments`, `n`) are validated by the mark constructors,
  with an error naming the argument.

### Minor improvements and fixes

- Violins on
  [`scale_y_binned()`](https://r-vellum.github.io/vellumplot/reference/scale_x_binned.md)
  estimate their density from the continuous values, so the outline is
  no longer lumpy and cut off.

- An all-missing aesthetic, or a continuous scale with no data and no
  limits, draws no legend.

- A two-vertex graph on the default stress layout no longer warns about
  data length.

- Faceted interactive plots without a `data_id` key elements as
  `"<panel>:<row>"`, so hovering one panel no longer lights up unrelated
  marks in others.

- [`md()`](https://r-vellum.github.io/vellumplot/reference/vl_md.md),
  [`vl_pattern()`](https://r-vellum.github.io/vellumplot/reference/vl_pattern.md),
  [`sketch()`](https://r-vellum.github.io/vellumplot/reference/vl_sketch.md),
  [`linear_gradient()`](https://r-vellum.github.io/vellumplot/reference/gradients.md)
  and
  [`radial_gradient()`](https://r-vellum.github.io/vellumplot/reference/gradients.md)
  are re-exported from vellum, so attaching both packages reports no
  conflicts.

## vellumplot 0.12.0

### New features

- [`select_interval()`](https://r-vellum.github.io/vellumplot/reference/select_interval.md)
  brushes a data range on `encodings` `"x"`, `"y"` or both, tested by
  data value so continuous, transformed, date and discrete axes and
  facets all work; `on =` remains as an alias.

- [`bi_class()`](https://r-vellum.github.io/vellumplot/reference/bi_class.md),
  [`bi_pal()`](https://r-vellum.github.io/vellumplot/reference/bi_pal.md),
  [`scale_fill_bivariate()`](https://r-vellum.github.io/vellumplot/reference/scale_fill_bivariate.md),
  [`scale_color_bivariate()`](https://r-vellum.github.io/vellumplot/reference/scale_fill_bivariate.md)
  and
  [`guide_bivariate()`](https://r-vellum.github.io/vellumplot/reference/guide_bivariate.md)
  draw bivariate choropleths with a 2-D legend, on
  [`mark_sf()`](https://r-vellum.github.io/vellumplot/reference/mark_sf.md)
  and ordinary marks.

- A mapped `linewidth` on
  [`mark_line()`](https://r-vellum.github.io/vellumplot/reference/mark_point.md)
  and
  [`mark_step()`](https://r-vellum.github.io/vellumplot/reference/mark_area.md)
  tapers smoothly along each series as one stroke, instead of one
  segment per span
  ([\#165](https://github.com/r-vellum/vellumplot/issues/165)).

- [`spec_diagnose()`](https://r-vellum.github.io/vellumplot/reference/spec_diagnose.md)
  takes a `PlotSpec`, reports rows that will not be shown per layer and
  reason, checks facet variables, mixed `color`/`fill` kinds and
  discrete palettes on continuous data, and prints a summary.

### Minor improvements and fixes

- Default date and datetime breaks span the trained range including
  `limits`, and an all-`NA` date column draws an axis with no ticks.

- Theme text sizes cascade from `text`; new
  [`rel()`](https://r-vellum.github.io/vellumplot/reference/rel.md)
  gives relative sizes and every complete theme takes `base_size` and
  `base_family`.

- A layer’s own data is faceted on the facet variables it has, and facet
  levels are the union over the plot and layer data, as in ggplot2.

- [`mark_rule()`](https://r-vellum.github.io/vellumplot/reference/mark_point.md)
  draws each rule in its own mapped `color`, `alpha` or `linetype`.

- `mark_text(repel = TRUE)` and `mark_label(repel = TRUE)` no longer
  crash when a row has a missing position or label.

- Missing values follow ggplot2: a missing category gets a trailing
  `"NA"` level, a missing facet value its own `"NA"` panel, and rows
  missing a continuous position are removed with one warning per layer.

- A plot drawn inside another (`annotate("sparkline")`,
  `annotate("grob")`) no longer resets the outer plot’s selection keys,
  [`filter_by()`](https://r-vellum.github.io/vellumplot/reference/filter_by.md)
  tags and page size.

- [`position_stack()`](https://r-vellum.github.io/vellumplot/reference/position.md)
  and
  [`position_fill()`](https://r-vellum.github.io/vellumplot/reference/position.md)
  stack like ggplot2: negative and positive heights separately, every
  row at an x, and grouped areas on the union of their x values; the
  first group level now sits on top.

- Legends merge only when they share the title and the same keys and
  labels, and any pair of keyed legends can merge.

- [`plot_provenance()`](https://r-vellum.github.io/vellumplot/reference/plot_provenance.md)
  records scale-refs for every trained scale, including `alpha`,
  `linetype`, `linewidth`, `pattern` and graph edge channels.

- Alt text names the drawn axes under
  [`coord_flip()`](https://r-vellum.github.io/vellumplot/reference/coord_cartesian.md)
  and follows
  [`labs()`](https://r-vellum.github.io/vellumplot/reference/labs.md)
  aliases for legends.

## vellumplot 0.11.1

### Minor improvements and fixes

- Violins, ridgelines and half-eyes estimate their density on the
  transformed values, so they draw cleanly on log and sqrt axes.

- An axis widened for density tails re-picks its breaks over the widened
  range; breaks you set are kept.

- `tooltip`, `data_id`, `hover_group`, `hover_color` and
  `selected_color` follow stats that reorder or summarise rows; a
  summarising stat keeps a value only if it is constant within each
  group or the layer.

- Provenance maps each element of a row-preserving stat (dot plot,
  outlier label, window, count) to its own source rows.

- The colour bar title no longer overlaps the top tick label, and labels
  on a horizontal bar no longer collide.

- A continuous `fill`, `color` or `alpha` varying along an area or
  ribbon series errors, as in ggplot2, instead of shattering the band.

- `scale_*_brewer()` and `scale_*_distiller()` draw the real ColorBrewer
  palettes, sized to the levels, and take `type` and `direction`.

## vellumplot 0.11.0

### Breaking changes

- On box plots, violins and ridgelines `color` strokes the outline and
  `fill` fills, as in ggplot2; the outline defaults to `"grey20"`.

### New features

- Every mark honours the `group` aesthetic, under one grouping rule for
  stats, positions and connected marks;
  [`spec_to_vegalite()`](https://r-vellum.github.io/vellumplot/reference/spec_to_vegalite.md)
  exports it as `detail`.

- `position_stack(vjust =)` and `position_fill(vjust =)` place labels
  within their stacked span.

### Minor improvements and fixes

- Violins, ridgelines and half-eyes fit their axis on transformed scales
  and free facet scales.

- The colour scale trains on `fill` values from every layer, even when
  another layer maps `color`, and errors when layers disagree on its
  kind.

- Dodge and stack apply to every mark that can use them, so error bars,
  ranges, cross-bars, text and labels follow dodged or stacked bars.

- Box plots, violins and slab-intervals split each category by group,
  side by side.

- Stats that reorder or summarise rows keep aesthetics aligned; hex, 2-D
  bins and 2-D densities compute per group, and an aesthetic varying
  within a group is dropped with a warning.

- A mark given a `position` it does not support errors, naming the
  positions it supports.

- A line or step mapped to a continuous colour stays connected,
  colouring each segment, and a continuous colour no longer groups a
  stat.

## vellumplot 0.10.0

### Breaking changes

- `guides(linewidth =)` and `lims(linewidth =)` address the new
  line-width scale; use `guides(edge_width =)` and `lims(edge_width =)`
  for graph edges.

- [`plot_lint()`](https://r-vellum.github.io/vellumplot/reference/plot_lint.md)’s
  optional arguments must be named, since they follow `...`.

### New features

- `linewidth` is mappable on
  [`mark_line()`](https://r-vellum.github.io/vellumplot/reference/mark_point.md),
  [`mark_step()`](https://r-vellum.github.io/vellumplot/reference/mark_area.md)
  and
  [`mark_segment()`](https://r-vellum.github.io/vellumplot/reference/mark_segment.md),
  with a new
  [`scale_linewidth()`](https://r-vellum.github.io/vellumplot/reference/scale_linewidth.md)
  and its own legend.

- [`mark_flow_map()`](https://r-vellum.github.io/vellumplot/reference/mark_graph.md)
  branches taper smoothly as one ribbon each.

- `guide_colourbar(n.breaks =)` sets roughly how many ticks a colour bar
  carries.

- [`guide_colourbar()`](https://r-vellum.github.io/vellumplot/reference/guides.md)
  gains `barwidth`, `barheight`, `ticks`, `ticks.colour` and
  `label.position`;
  [`guide_colorbar()`](https://r-vellum.github.io/vellumplot/reference/guides.md)
  is an alias.

- New
  [`guide_coloursteps()`](https://r-vellum.github.io/vellumplot/reference/guides.md)
  (alias
  [`guide_colorsteps()`](https://r-vellum.github.io/vellumplot/reference/guides.md))
  draws a binned colour scale as a segmented bar.

- `guide_legend(nested = TRUE)` draws a size legend as nested bubbles.

- [`guide_legend()`](https://r-vellum.github.io/vellumplot/reference/guides.md)
  gains `override.aes`.

- [`ease_aes()`](https://r-vellum.github.io/vellumplot/reference/ease_aes.md)
  takes `position`, `color`, `size` and `alpha` to ease each aesthetic
  on its own curve.

- New
  [`mark_sf_label()`](https://r-vellum.github.io/vellumplot/reference/mark_sf_label.md)
  labels `sf` features at their interior point.

- [`scale_x_continuous()`](https://r-vellum.github.io/vellumplot/reference/scale_x_continuous.md)
  and
  [`scale_y_continuous()`](https://r-vellum.github.io/vellumplot/reference/scale_x_continuous.md)
  gain `expand`.

- [`theme_sketch()`](https://r-vellum.github.io/vellumplot/reference/theme_sketch.md)
  sketches the plot’s current theme instead of resetting it.

- New
  [`mark_outlier_label()`](https://r-vellum.github.io/vellumplot/reference/mark_outlier_label.md)
  labels only the outliers.

- New
  [`mark_series_label()`](https://r-vellum.github.io/vellumplot/reference/mark_series_label.md)
  labels each colour series at its line end.

- New
  [`mark_signif()`](https://r-vellum.github.io/vellumplot/reference/mark_signif.md)
  draws significance brackets with p-values or stars.

- New
  [`scale_color_steps()`](https://r-vellum.github.io/vellumplot/reference/scale_fill_binned.md)
  and
  [`scale_fill_steps()`](https://r-vellum.github.io/vellumplot/reference/scale_fill_binned.md)
  aliases of the binned colour scales.

- Knitting to HTML emits inline SVG; other targets keep the device
  render.

- New
  [`plot_data_uri()`](https://r-vellum.github.io/vellumplot/reference/plot_data_uri.md)
  encodes a plot as a `data:` URI (SVG or PNG).

- New
  [`theme_light()`](https://r-vellum.github.io/vellumplot/reference/theme_gray.md),
  [`theme_dark()`](https://r-vellum.github.io/vellumplot/reference/theme_gray.md)
  and
  [`theme_linedraw()`](https://r-vellum.github.io/vellumplot/reference/theme_gray.md).

- New `scale_*_viridis_c()`, `scale_*_viridis_d()`, `scale_*_brewer()`,
  `scale_*_distiller()` and `scale_*_gradientn()`.

- [`scale_color_continuous()`](https://r-vellum.github.io/vellumplot/reference/scale_color_continuous.md)
  and
  [`scale_fill_continuous()`](https://r-vellum.github.io/vellumplot/reference/scale_color_continuous.md)
  gain `limits`.

- The graph layout registry gains `gem`, `graphopt`, `dh` and `lgl`.

- New
  [`vwaffle()`](https://r-vellum.github.io/vellumplot/reference/vwaffle.md)
  draws waffle charts.

- New
  [`position_sina()`](https://r-vellum.github.io/vellumplot/reference/position.md)
  (`position = "sina"`).

- New
  [`mark_raincloud()`](https://r-vellum.github.io/vellumplot/reference/mark_raincloud.md)
  combines a half-eye cloud with sina rain.

- New
  [`mark_abline()`](https://r-vellum.github.io/vellumplot/reference/mark_abline.md),
  [`mark_function()`](https://r-vellum.github.io/vellumplot/reference/mark_abline.md),
  [`mark_pointrange()`](https://r-vellum.github.io/vellumplot/reference/mark_boxplot.md),
  [`mark_crossbar()`](https://r-vellum.github.io/vellumplot/reference/mark_boxplot.md)
  and
  [`mark_count()`](https://r-vellum.github.io/vellumplot/reference/mark_count.md).

- [`plot_lint()`](https://r-vellum.github.io/vellumplot/reference/plot_lint.md)
  passes every
  [`vellum::vl_lint()`](https://r-vellum.github.io/vellum/reference/vl_lint.html)
  argument (`exclude`, `cvd`, `rules`, `min_text_pt`), returns finding
  boxes (`x0`, `y0`, `x1`, `y1`), and its grammar rules are in the
  engine’s rule registry
  ([\#147](https://github.com/r-vellum/vellumplot/issues/147)).

### Minor improvements and fixes

- Requires vellum \>= 0.6.8.

- Tagged PDFs tag marks as artifacts, so screen readers no longer
  announce internal ids
  ([\#145](https://github.com/r-vellum/vellumplot/issues/145)).

- [`spec_from_json()`](https://r-vellum.github.io/vellumplot/reference/spec_to_json.md)
  reads back a spec with a coord, and integer stat parameters survive a
  spec round trip.

- Provenance row keys index the whole table under facets and for layer
  data, and
  [`provenance_payload()`](https://r-vellum.github.io/vellumplot/reference/provenance_payload.md)
  gains a `sources` block.

- [`inset()`](https://r-vellum.github.io/vellumplot/reference/inset.md),
  [`repeat_()`](https://r-vellum.github.io/vellumplot/reference/repeat_.md),
  [`vgraph()`](https://r-vellum.github.io/vellumplot/reference/vgraph.md)
  on an empty graph and chord diagrams with negative flows report clear
  errors.

- [`mark_raster()`](https://r-vellum.github.io/vellumplot/reference/mark_tile.md)
  errors on categorical or irregular grids, pointing to
  [`mark_tile()`](https://r-vellum.github.io/vellumplot/reference/mark_tile.md).

- [`as_spec()`](https://r-vellum.github.io/vellumplot/reference/as_spec.md)
  refuses plots with interactivity or animation instead of dropping
  them.

- Ordered factors and POSIXct time zones survive a spec round trip.

- [`spec_to_vegalite()`](https://r-vellum.github.io/vellumplot/reference/spec_to_vegalite.md)
  and
  [`spec_from_vegalite()`](https://r-vellum.github.io/vellumplot/reference/spec_to_vegalite.md)
  drop and report unsupported features instead of crashing, including
  two aesthetics on one channel.

- `mark_text(label = "...")` with a constant label draws, and a text
  mark without `label` errors.

- [`mark_series_label()`](https://r-vellum.github.io/vellumplot/reference/mark_series_label.md)
  errors clearly on a discrete x.

- [`mark_sf_label()`](https://r-vellum.github.io/vellumplot/reference/mark_sf_label.md)
  skips empty geometries.

- `guide_legend(override.aes =)` survives legend merging.

- [`guide_colourbar()`](https://r-vellum.github.io/vellumplot/reference/guides.md)
  and
  [`guide_coloursteps()`](https://r-vellum.github.io/vellumplot/reference/guides.md)
  fix reversed labels, horizontal overflow, `barwidth` on horizontal
  bars and NA swatches.

- An empty facet cell no longer crashes a mark with an
  [`after_stat()`](https://r-vellum.github.io/vellumplot/reference/after_stat.md)
  channel, or any aggregating mark in
  [`facet_grid()`](https://r-vellum.github.io/vellumplot/reference/facet_wrap.md).

- [`mcp_serve()`](https://r-vellum.github.io/vellumplot/reference/mcp_serve.md)
  handles more than one request per process.

- [`from_spec()`](https://r-vellum.github.io/vellumplot/reference/as_spec.md)
  and
  [`vplot_from_spec()`](https://r-vellum.github.io/vellumplot/reference/spec_diagnose.md)
  honour supplied `data`.

- [`transition_states()`](https://r-vellum.github.io/vellumplot/reference/transition_states.md)
  filters a layer’s own data per keyframe.

- Non-looping
  [`transition_reveal()`](https://r-vellum.github.io/vellumplot/reference/transition_reveal.md)
  and
  [`transition_time()`](https://r-vellum.github.io/vellumplot/reference/transition_time.md)
  reach their final keyframe.

- `labs(x = NULL)` blanks the axis title.

- Many arguments are validated earlier with clearer errors.

- A discrete axis no longer draws minor gridlines.

- A guide without a title reserves no title band.

- An `NA` facet value drops the row consistently.

- Stacked bars and areas drop an `NA` height instead of breaking the
  stack.

- A non-finite break draws no gridline, tick or label.

- Serializing a preset theme with `element_*()` overrides warns.

- [`clip_to()`](https://r-vellum.github.io/vellumplot/reference/clip.md)
  rejects a vertex with an `NA` group.

- `alpha`, `linewidth` and mapped `size` are honoured on marks that
  ignored them.

- One-sided limits such as `ylim(0, NA)` train the open end from the
  data.

- Numbers on a discrete axis sort numerically.

- A factor and a character layer on one discrete axis combine correctly.

- [`mark_pie()`](https://r-vellum.github.io/vellumplot/reference/mark_pie.md)
  and
  [`mark_donut()`](https://r-vellum.github.io/vellumplot/reference/mark_pie.md)
  accept a constant `x`.

- [`mark_edge_bundle()`](https://r-vellum.github.io/vellumplot/reference/mark_graph.md)
  and
  [`mark_flow_map()`](https://r-vellum.github.io/vellumplot/reference/mark_graph.md)
  accept `effects =`.

- `layout = "dendrogram"` on a disconnected graph errors clearly.

- [`vtable()`](https://r-vellum.github.io/vellumplot/reference/vtable.md)
  draws a blank cell for a short or empty sparkline.

- Faceting on a non-syntactic column name round-trips through
  [`as_spec()`](https://r-vellum.github.io/vellumplot/reference/as_spec.md).

- A variable colouring both nodes and edges draws one legend
  ([\#94](https://github.com/r-vellum/vellumplot/issues/94)).

- Animated SVGs keep their clips across frames (vellum \>= 0.6.7).

- [`mark_contour_filled()`](https://r-vellum.github.io/vellumplot/reference/mark_contour.md)
  closes bands along the grid boundary.

- [`mark_scalebar()`](https://r-vellum.github.io/vellumplot/reference/map_decorations.md)
  labels read left to right in every corner.

- [`mark_sf()`](https://r-vellum.github.io/vellumplot/reference/mark_sf.md)
  keeps a constant `fill` and `color` apart.

## vellumplot 0.9.0

### Breaking changes

- [`glow()`](https://r-vellum.github.io/vellumplot/reference/glow.md)
  and
  [`shadow()`](https://r-vellum.github.io/vellumplot/reference/shadow.md)
  draw with a real Gaussian blur instead of stacked copies;
  [`glow()`](https://r-vellum.github.io/vellumplot/reference/glow.md)’s
  `layers` and `blend` no longer stack copies.

- The `seed` argument of `mark_text(repel = TRUE)` and
  `mark_label(repel = TRUE)` is inert: the repel solver is
  deterministic.

- `isoband` is no longer needed:
  [`mark_contour()`](https://r-vellum.github.io/vellumplot/reference/mark_contour.md)
  and
  [`mark_contour_filled()`](https://r-vellum.github.io/vellumplot/reference/mark_contour.md)
  trace contours with
  [`vellum::vl_contour()`](https://r-vellum.github.io/vellum/reference/vl_contour.html).

### New features

- `mark_sf(merge = TRUE)` dissolves adjacent features that share a fill
  into one region, removing internal borders; it is ignored on
  interactive layers.

- `axis.text.x` and `axis.text.y` honour `angle`, and long horizontal
  discrete tick labels wrap onto several lines instead of colliding.

- [`pdf_pages()`](https://r-vellum.github.io/vellumplot/reference/documents.md)
  writes several plots, or one plot per facet cell, into one multi-page
  PDF;
  [`render_all()`](https://r-vellum.github.io/vellumplot/reference/documents.md)
  renders a list of plots in parallel.

- [`mark_text()`](https://r-vellum.github.io/vellumplot/reference/mark_text.md)
  and
  [`mark_label()`](https://r-vellum.github.io/vellumplot/reference/mark_text.md)
  gain `effects =` and accept
  [`glow()`](https://r-vellum.github.io/vellumplot/reference/glow.md)
  and
  [`shadow()`](https://r-vellum.github.io/vellumplot/reference/shadow.md).

- `element_text(cex = )` sets a size multiplier that cascades through
  the theme, and axis tick labels use tabular figures.

- [`vvenn()`](https://r-vellum.github.io/vellumplot/reference/vvenn.md)
  draws 2- or 3-set Venn diagrams whose regions are solid geometry,
  filled and labelled by their counts.

- A point `shape` can be an SVG icon (a path `d` string or a `.svg`
  file), constant or mapped through `scale_shape(values = )`.

- `render_plot(cvd = )` renders a PNG through a colour-vision-deficiency
  simulation.

- [`plot_lint()`](https://r-vellum.github.io/vellumplot/reference/plot_lint.md)
  flags legibility problems: small text, low contrast, off-canvas or
  overlapping labels, single-level encodings, long legends.

- [`pattern_hatch()`](https://r-vellum.github.io/vellumplot/reference/pattern_hatch.md)
  adds a vector hatch fill, usable as a constant `fill` or a
  [`scale_pattern()`](https://r-vellum.github.io/vellumplot/reference/scale_pattern.md)
  value.

- Tagged PDFs mark gridlines, ticks and backgrounds as artifacts, so
  screen readers skip them.

- [`plot_manifest()`](https://r-vellum.github.io/vellumplot/reference/plot_manifest.md)
  fingerprints the resolved fonts, and
  [`plot_verify()`](https://r-vellum.github.io/vellumplot/reference/plot_verify.md)
  reports a font mismatch (`fonts_ok`) apart from a data mismatch
  (`data_ok`).

- `mark_text(repel = TRUE)` and `mark_label(repel = TRUE)` work on
  faceted, polar and
  [`coord_trans()`](https://r-vellum.github.io/vellumplot/reference/coord_trans.md)
  plots, solved per panel.

- [`mark_text_path()`](https://r-vellum.github.io/vellumplot/reference/mark_text_path.md)
  sets one label per group along its path, each glyph following the
  tangent.

- Long plot titles, subtitles and captions wrap to the page width.

- [`mark_line()`](https://r-vellum.github.io/vellumplot/reference/mark_point.md),
  [`mark_step()`](https://r-vellum.github.io/vellumplot/reference/mark_area.md),
  [`mark_area()`](https://r-vellum.github.io/vellumplot/reference/mark_area.md),
  [`mark_ribbon()`](https://r-vellum.github.io/vellumplot/reference/mark_area.md),
  [`mark_text()`](https://r-vellum.github.io/vellumplot/reference/mark_text.md)
  and the sf polygon marks can be keyed with `data_id` for
  interactivity.

- [`as_spec()`](https://r-vellum.github.io/vellumplot/reference/as_spec.md),
  [`from_spec()`](https://r-vellum.github.io/vellumplot/reference/as_spec.md),
  [`spec_to_json()`](https://r-vellum.github.io/vellumplot/reference/spec_to_json.md),
  [`spec_from_json()`](https://r-vellum.github.io/vellumplot/reference/spec_to_json.md)
  and
  [`spec_schema()`](https://r-vellum.github.io/vellumplot/reference/spec_schema.md)
  serialize a plot as a portable document, refusing what a document
  cannot carry with a `vellumplot_unserializable` error.

- [`spec_fields()`](https://r-vellum.github.io/vellumplot/reference/spec_fields.md),
  [`vplot_from_spec()`](https://r-vellum.github.io/vellumplot/reference/spec_diagnose.md),
  [`spec_diagnose()`](https://r-vellum.github.io/vellumplot/reference/spec_diagnose.md),
  [`mcp_serve()`](https://r-vellum.github.io/vellumplot/reference/mcp_serve.md)
  and
  [`vplot_ask()`](https://r-vellum.github.io/vellumplot/reference/vplot_ask.md)
  support generating validated plot specs from LLMs and agents.

- [`spec_to_vegalite()`](https://r-vellum.github.io/vellumplot/reference/spec_to_vegalite.md)
  and
  [`spec_from_vegalite()`](https://r-vellum.github.io/vellumplot/reference/spec_to_vegalite.md)
  translate a documented subset of plots to and from Vega-Lite,
  reporting what they cannot map.

- [`inspect_source()`](https://r-vellum.github.io/vellumplot/reference/inspect_source.md)
  asks a host to surface the data rows behind a clicked or hovered
  element.

- [`provenance_join()`](https://r-vellum.github.io/vellumplot/reference/provenance_join.md),
  [`provenance_payload()`](https://r-vellum.github.io/vellumplot/reference/provenance_payload.md),
  [`plot_manifest()`](https://r-vellum.github.io/vellumplot/reference/plot_manifest.md),
  `plot_svg(manifest = TRUE)` and
  [`plot_verify()`](https://r-vellum.github.io/vellumplot/reference/plot_verify.md)
  tie drawn elements to their data and let a figure be checked against
  it.

- `coord_sf(graticule = TRUE)` draws reprojected meridians and
  parallels;
  [`mark_scalebar()`](https://r-vellum.github.io/vellumplot/reference/map_decorations.md)
  and
  [`mark_compass()`](https://r-vellum.github.io/vellumplot/reference/map_decorations.md)
  add a scale bar and a north arrow.

- [`transition_states()`](https://r-vellum.github.io/vellumplot/reference/transition_states.md),
  [`transition_time()`](https://r-vellum.github.io/vellumplot/reference/transition_time.md),
  [`transition_reveal()`](https://r-vellum.github.io/vellumplot/reference/transition_reveal.md),
  [`animate()`](https://r-vellum.github.io/vellumplot/reference/animate.md),
  [`ease_aes()`](https://r-vellum.github.io/vellumplot/reference/ease_aes.md)
  and
  [`anim_save()`](https://r-vellum.github.io/vellumplot/reference/anim_save.md)
  add keyframe animation, saved as GIF, animated PNG or animated SVG.

### Minor improvements and fixes

- [`mark_label()`](https://r-vellum.github.io/vellumplot/reference/mark_text.md)’s
  background box is keyed as its hit target, and the interval bars of
  [`mark_interval()`](https://r-vellum.github.io/vellumplot/reference/mark_halfeye.md)
  and
  [`mark_halfeye()`](https://r-vellum.github.io/vellumplot/reference/mark_halfeye.md)
  carry the datum key.

## vellumplot 0.8.0

### Breaking changes

- [`mark_text()`](https://r-vellum.github.io/vellumplot/reference/mark_text.md),
  [`mark_label()`](https://r-vellum.github.io/vellumplot/reference/mark_text.md)
  and
  [`mark_node_text()`](https://r-vellum.github.io/vellumplot/reference/mark_graph.md)
  lose the unused `max_overlaps` argument.

### New features

- [`mark_flow_map()`](https://r-vellum.github.io/vellumplot/reference/mark_graph.md)
  draws a one-to-many flow map on a
  [`vgraph()`](https://r-vellum.github.io/vellumplot/reference/vgraph.md)
  plot, with branch widths tracking flow volume.

- [`mark_edge_bundle()`](https://r-vellum.github.io/vellumplot/reference/mark_graph.md)
  draws a graph’s edges as bundled curves.

- [`vchord()`](https://r-vellum.github.io/vellumplot/reference/vchord.md)
  and
  [`mark_chord()`](https://r-vellum.github.io/vellumplot/reference/vchord.md)
  draw directed chord diagrams.

- [`vgraph()`](https://r-vellum.github.io/vellumplot/reference/vgraph.md)
  accepts `hclust` and `dendrogram` objects and gains `"dendrogram"` and
  `"unrooted"` layouts;
  [`vdendrogram()`](https://r-vellum.github.io/vellumplot/reference/vdendrogram.md)
  is a preset.

- `mark_edges(routing = "elbow")` gains `elbow_at` and `elbow_axis`.

- [`vhierarchy()`](https://r-vellum.github.io/vellumplot/reference/vhierarchy.md)
  respects `scale_fill_*()` and gains `lighten`; mapping `fill` colours
  every node by that variable.

### Minor improvements and fixes

- Degenerate inputs no longer break the layout: a single value under
  [`coord_fixed()`](https://r-vellum.github.io/vellumplot/reference/coord_cartesian.md),
  a polar-centred map, collinear circle-pack leaves.

- A very deep hierarchy or dendrogram aborts with a clear message.

- `mark_line(window = )` requires a positive integer `k`.

- [`condition()`](https://r-vellum.github.io/vellumplot/reference/condition.md)
  carries a negative or computed constant `if_false` into the
  interaction model.

- A genuine error in a faceted layer whose data lacks the facet variable
  is no longer swallowed.

- `mark_point(auto = TRUE)` no longer datashades under
  [`coord_polar()`](https://r-vellum.github.io/vellumplot/reference/coord_polar.md)
  or
  [`coord_trans()`](https://r-vellum.github.io/vellumplot/reference/coord_trans.md).

- [`vsankey()`](https://r-vellum.github.io/vellumplot/reference/vsankey.md)
  and
  [`mark_sankey()`](https://r-vellum.github.io/vellumplot/reference/vsankey.md)
  abort when a column’s nodes cannot fit, pointing at `node_gap`.

- Summarising bars drop categories whose summary is `NA` with a warning,
  and keep `color` and `fill` aligned.

- Position, size, alpha and edge scales reject malformed `limits` or
  `range` with a clear message;
  [`scale_size_area()`](https://r-vellum.github.io/vellumplot/reference/scale_size.md)
  validates `max_size`.

- [`add_marginal()`](https://r-vellum.github.io/vellumplot/reference/add_marginal.md)
  rejects a factor mapping.

- [`select_point()`](https://r-vellum.github.io/vellumplot/reference/select_point.md),
  [`select_interval()`](https://r-vellum.github.io/vellumplot/reference/select_interval.md),
  [`vgraph()`](https://r-vellum.github.io/vellumplot/reference/vgraph.md)
  and
  [`area()`](https://r-vellum.github.io/vellumplot/reference/area.md)
  validate their arguments.

- [`mark_text()`](https://r-vellum.github.io/vellumplot/reference/mark_text.md)
  honours `hjust` and `vjust` passed as variables.

- `mark_node_text(label = )` overrides the default vertex name.

## vellumplot 0.7.0

### Breaking changes

- [`vhierarchy()`](https://r-vellum.github.io/vellumplot/reference/vhierarchy.md)
  draws sunbursts, icicles, treemaps and circle packs from one parent
  list, and replaces `vsunburst()` and `mark_sunburst()`.

### New features

- [`select_point()`](https://r-vellum.github.io/vellumplot/reference/select_point.md),
  [`select_interval()`](https://r-vellum.github.io/vellumplot/reference/select_interval.md),
  [`condition()`](https://r-vellum.github.io/vellumplot/reference/condition.md),
  [`filter_by()`](https://r-vellum.github.io/vellumplot/reference/filter_by.md),
  [`bind_scale()`](https://r-vellum.github.io/vellumplot/reference/bind_scale.md),
  [`add_selection()`](https://r-vellum.github.io/vellumplot/reference/add_selection.md)
  and
  [`interaction_model()`](https://r-vellum.github.io/vellumplot/reference/interaction_model.md)
  declare interactivity in the plot spec; they are inert on a static
  render.

- `select_point(group_by = )` links whole groups on hover and click.

### Minor improvements and fixes

- Sunbursts, polar pies and graph self-loops are no longer mirrored, and
  sunbursts wind clockwise from twelve o’clock.

## vellumplot 0.6.0

### Breaking changes

- The hole fraction is `inner_radius` everywhere
  ([`mark_donut()`](https://r-vellum.github.io/vellumplot/reference/mark_pie.md)
  was `hole`), and
  [`mark_ridgeline()`](https://r-vellum.github.io/vellumplot/reference/mark_violin.md)’s
  overlap control is `height` (was `scale`).

### New features

- [`vsankey()`](https://r-vellum.github.io/vellumplot/reference/vsankey.md)
  and
  [`mark_sankey()`](https://r-vellum.github.io/vellumplot/reference/vsankey.md)
  draw sankey diagrams from a flow list.

- [`vsankey()`](https://r-vellum.github.io/vellumplot/reference/vsankey.md)
  gains `show_values`, `flow_color`, `node_width` and `node_gap`, and
  orders nodes to minimise ribbon crossings.

- `vsunburst()` and `mark_sunburst()` draw radial hierarchies.

- [`mark_halfeye()`](https://r-vellum.github.io/vellumplot/reference/mark_halfeye.md)
  and
  [`mark_interval()`](https://r-vellum.github.io/vellumplot/reference/mark_halfeye.md)
  draw ggdist-style slab and interval marks.

- [`coord_radial()`](https://r-vellum.github.io/vellumplot/reference/coord_polar.md)
  adds partial arcs (`end`) and donut holes (`inner_radius`).

- [`scale_size_area()`](https://r-vellum.github.io/vellumplot/reference/scale_size.md)
  maps a value to marker area.

- [`position_nudge()`](https://r-vellum.github.io/vellumplot/reference/position.md),
  [`position_jitter()`](https://r-vellum.github.io/vellumplot/reference/position.md),
  [`position_dodge()`](https://r-vellum.github.io/vellumplot/reference/position.md),
  [`position_dodge2()`](https://r-vellum.github.io/vellumplot/reference/position.md)
  and
  [`position_jitterdodge()`](https://r-vellum.github.io/vellumplot/reference/position.md)
  take parameters.

- `mark_text(repel = TRUE)` and `mark_label(repel = TRUE)` move
  overlapping labels apart with leader lines (single cartesian panel
  only).

- `mark_line(window = )` applies rolling, cumulative, offset and rank
  transforms per group.

- [`scale_color_gradient2()`](https://r-vellum.github.io/vellumplot/reference/scale_color_continuous.md)
  and
  [`scale_fill_gradient2()`](https://r-vellum.github.io/vellumplot/reference/scale_color_continuous.md)
  add diverging colour scales.

- `trans = "symlog"` adds a symmetric-log position axis.

- [`mark_ellipse()`](https://r-vellum.github.io/vellumplot/reference/mark_ellipse.md)
  and
  [`mark_hull()`](https://r-vellum.github.io/vellumplot/reference/mark_ellipse.md)
  enclose groups of points.

- [`mark_smooth()`](https://r-vellum.github.io/vellumplot/reference/mark_histogram.md)
  fits `"loess"`, `"glm"`, `"gam"` and `"rq"`, with new `formula`,
  `span` and `method.args`; `method = "auto"` follows ggplot2.

- [`mark_ecdf()`](https://r-vellum.github.io/vellumplot/reference/mark_ecdf.md),
  [`mark_contour()`](https://r-vellum.github.io/vellumplot/reference/mark_contour.md),
  [`mark_contour_filled()`](https://r-vellum.github.io/vellumplot/reference/mark_contour.md),
  [`mark_dotplot()`](https://r-vellum.github.io/vellumplot/reference/mark_violin.md),
  [`mark_qq()`](https://r-vellum.github.io/vellumplot/reference/mark_ecdf.md)
  and
  [`mark_qq_line()`](https://r-vellum.github.io/vellumplot/reference/mark_ecdf.md)
  accept `sketch =`;
  [`mark_pie()`](https://r-vellum.github.io/vellumplot/reference/mark_pie.md)
  and
  [`mark_donut()`](https://r-vellum.github.io/vellumplot/reference/mark_pie.md)
  accept `blend =`.

- Cartesian panels are pannable and gridlines are tagged, so interactive
  hosts can pan and zoom.

- Continuous colour scales attach `filter_value` and a `colorbar`
  descriptor for interactive value-range filters.

- Panels carry a `scales` descriptor so hosts can map pixels to data
  values.

### Minor improvements and fixes

- `vsunburst()` colours wedges by top-level branch and winds clockwise
  from twelve o’clock.

- [`vsankey()`](https://r-vellum.github.io/vellumplot/reference/vsankey.md)
  reserves margin so node labels stay on the panel.

- `vsunburst()` rejects missing or negative leaf values;
  [`mark_halfeye()`](https://r-vellum.github.io/vellumplot/reference/mark_halfeye.md)
  and
  [`mark_interval()`](https://r-vellum.github.io/vellumplot/reference/mark_halfeye.md)
  skip thin categories with a warning and reject `width =`.

## vellumplot 0.5.0

### New features

- Continuous position scales gain `sec.axis`, with
  [`sec_axis()`](https://r-vellum.github.io/vellumplot/reference/sec_axis.md)
  and
  [`dup_axis()`](https://r-vellum.github.io/vellumplot/reference/sec_axis.md).

- [`mark_line()`](https://r-vellum.github.io/vellumplot/reference/mark_point.md),
  [`mark_step()`](https://r-vellum.github.io/vellumplot/reference/mark_area.md),
  [`mark_segment()`](https://r-vellum.github.io/vellumplot/reference/mark_segment.md)
  and
  [`mark_edges()`](https://r-vellum.github.io/vellumplot/reference/mark_graph.md)
  gain `auto = TRUE` to datashade large inputs.

- `mark_datashade(spread = )` spreads single-pixel marks.

- Continuous and binned colour scales interpolate in Oklab by default;
  `options(vellumplot.color.interpolation = "srgb")` restores the old
  ramps.

- [`mark_errorbar()`](https://r-vellum.github.io/vellumplot/reference/mark_boxplot.md)
  and
  [`mark_linerange()`](https://r-vellum.github.io/vellumplot/reference/mark_boxplot.md)
  take interactivity keys.

- [`scale_shape()`](https://r-vellum.github.io/vellumplot/reference/scale_shape.md)
  adds `"triangle_down"` and `"star"`.

### Minor improvements and fixes

- Rich
  [`md()`](https://r-vellum.github.io/vellumplot/reference/vl_md.md)
  legend titles are measured, so they no longer clip.

## vellumplot 0.4.0

### New features

- [`mark_datashade()`](https://r-vellum.github.io/vellumplot/reference/mark_datashade.md)
  shades categorically by a mapped discrete colour, with a legend, and
  gains `span` and `clip`.

- [`mark_image()`](https://r-vellum.github.io/vellumplot/reference/mark_image.md)
  draws images at data points
  ([\#33](https://github.com/r-vellum/vellumplot/issues/33)).

- [`coord_trans()`](https://r-vellum.github.io/vellumplot/reference/coord_trans.md)
  warps the display of position axes.

- [`add_marginal()`](https://r-vellum.github.io/vellumplot/reference/add_marginal.md)
  draws marginal densities or histograms.

- [`mark_area()`](https://r-vellum.github.io/vellumplot/reference/mark_area.md)
  gains `position` and stacks by default.

- [`theme()`](https://r-vellum.github.io/vellumplot/reference/theme_gray.md)
  styles a composition’s figure-level title bands, legend and tags.

### Minor improvements and fixes

- [`mark_violin()`](https://r-vellum.github.io/vellumplot/reference/mark_violin.md)
  and
  [`mark_ridgeline()`](https://r-vellum.github.io/vellumplot/reference/mark_violin.md)
  no longer clip at the panel edges.

- Constant positional values (`y = 0`) train the scales, and `xend` and
  `yend` extend the axis range.

- [`mark_sf()`](https://r-vellum.github.io/vellumplot/reference/mark_sf.md)
  compiles large non-interactive maps much faster.

- [`mark_segment()`](https://r-vellum.github.io/vellumplot/reference/mark_segment.md),
  [`mark_linerange()`](https://r-vellum.github.io/vellumplot/reference/mark_boxplot.md),
  [`mark_rule()`](https://r-vellum.github.io/vellumplot/reference/mark_point.md),
  [`mark_errorbar()`](https://r-vellum.github.io/vellumplot/reference/mark_boxplot.md),
  [`mark_rug()`](https://r-vellum.github.io/vellumplot/reference/mark_ecdf.md),
  [`mark_edges()`](https://r-vellum.github.io/vellumplot/reference/mark_graph.md)
  and
  [`mark_contour()`](https://r-vellum.github.io/vellumplot/reference/mark_contour.md)
  honour `linetype`
  ([\#30](https://github.com/r-vellum/vellumplot/issues/30)).

- `annotate("rect", ...)` honours infinite bounds
  ([\#29](https://github.com/r-vellum/vellumplot/issues/29)).

- Continuous labels no longer group thousands by default
  ([\#27](https://github.com/r-vellum/vellumplot/issues/27)).

- Invalid `design` areas, per-row interactivity values, theme settings,
  [`vplot()`](https://r-vellum.github.io/vellumplot/reference/vplot.md)
  sizes and short shape, linetype or binned palettes error clearly.

- [`facet_grid()`](https://r-vellum.github.io/vellumplot/reference/facet_wrap.md)
  alt text names the row and column variables.

- Gradient fills on marks that do not support them error clearly.

- Horizontal colour bars draw the `NA` key,
  `guide_legend(reverse = TRUE)` flips colour bars, and minor gridlines
  follow uneven breaks.

- Numeric facet variables order numerically.

- Bars and areas on log or square-root axes draw from the axis floor,
  and reversed limits stay reversed.

- Grouped `after_stat(density)` and `after_stat(prop)` normalise per
  group.

- [`coord_trans()`](https://r-vellum.github.io/vellumplot/reference/coord_trans.md)
  rejects `"reverse"` and bars on nonlinear axes; bin stats abort
  cleanly on all-`NA` input; duplicated raster cells error.

- Composition auto-tags continue past 26 plots (`AA`, `AB`, …).

- [`mark_label()`](https://r-vellum.github.io/vellumplot/reference/mark_text.md)
  honours mapped `fill`, several density marks honour `alpha`, and
  [`mark_rug()`](https://r-vellum.github.io/vellumplot/reference/mark_ecdf.md)
  honours mapped `color`.

- `hover_colour` and `selected_colour` are recognised, and a British
  `colour =` stops the default count fill of
  [`mark_bin2d()`](https://r-vellum.github.io/vellumplot/reference/mark_tile.md)
  and
  [`mark_hex()`](https://r-vellum.github.io/vellumplot/reference/mark_tile.md).

- [`vgraph()`](https://r-vellum.github.io/vellumplot/reference/vgraph.md)
  warns when a vertex or edge attribute clashes with a layout column.

## vellumplot 0.3.0

### New features

- [`mark_contour()`](https://r-vellum.github.io/vellumplot/reference/mark_contour.md)
  and
  [`mark_contour_filled()`](https://r-vellum.github.io/vellumplot/reference/mark_contour.md)
  draw 2-D density contours or contour a supplied `z` surface.

- [`scale_x_binned()`](https://r-vellum.github.io/vellumplot/reference/scale_x_binned.md)
  and
  [`scale_y_binned()`](https://r-vellum.github.io/vellumplot/reference/scale_x_binned.md)
  bin a continuous axis.

- [`mark_text()`](https://r-vellum.github.io/vellumplot/reference/mark_text.md)
  draws rich
  [`md()`](https://r-vellum.github.io/vellumplot/reference/vl_md.md)
  labels and multi-line labels.

- [`plot_alt()`](https://r-vellum.github.io/vellumplot/reference/plot_alt.md)
  and `labs(alt = )` give every plot alt text, carried into SVG and
  tagged PDF output.

- `colour =` works as an alias for `color`, and `scale_colour_*()`
  aliases are added.

### Minor improvements and fixes

- Uses vellum’s renamed `vl_*()` graphics primitives.

- Mapped `size` and `shape` show an “NA” key, and `NA` shapes no longer
  error.

- Generated alt text honours scale names, the count axis and graphs.

## vellumplot 0.2.1

- Requires vellum 0.1.1 or later, for its compound `native + mm` unit.

- [`mark_text()`](https://r-vellum.github.io/vellumplot/reference/mark_text.md)
  and
  [`mark_label()`](https://r-vellum.github.io/vellumplot/reference/mark_text.md)
  gain `nudge_x` and `nudge_y`, in millimetres.

- [`shadow()`](https://r-vellum.github.io/vellumplot/reference/shadow.md)’s
  `x` and `y` offsets are in millimetres, with new defaults.

## vellumplot 0.2.0

### New features

- [`scale_x_date()`](https://r-vellum.github.io/vellumplot/reference/scale_x_date.md),
  [`scale_x_datetime()`](https://r-vellum.github.io/vellumplot/reference/scale_x_date.md),
  [`scale_x_time()`](https://r-vellum.github.io/vellumplot/reference/scale_x_date.md)
  and their `y` twins add date and time axes.

- [`scale_alpha()`](https://r-vellum.github.io/vellumplot/reference/scale_alpha.md)
  and
  [`scale_linetype()`](https://r-vellum.github.io/vellumplot/reference/scale_linetype.md)
  add mapped opacity and line types.

- `scale_*_identity()` scales use data values as they are.

- [`xlim()`](https://r-vellum.github.io/vellumplot/reference/lims.md),
  [`ylim()`](https://r-vellum.github.io/vellumplot/reference/lims.md)
  and
  [`lims()`](https://r-vellum.github.io/vellumplot/reference/lims.md)
  set limits.

- [`guides()`](https://r-vellum.github.io/vellumplot/reference/guides.md)
  and `guide_legend(reverse = , title = )` control legends.

- [`mark_ecdf()`](https://r-vellum.github.io/vellumplot/reference/mark_ecdf.md),
  [`mark_rug()`](https://r-vellum.github.io/vellumplot/reference/mark_ecdf.md),
  [`mark_qq()`](https://r-vellum.github.io/vellumplot/reference/mark_ecdf.md)
  and
  [`mark_qq_line()`](https://r-vellum.github.io/vellumplot/reference/mark_ecdf.md)
  add distribution marks.

- [`mark_violin()`](https://r-vellum.github.io/vellumplot/reference/mark_violin.md),
  [`mark_ridgeline()`](https://r-vellum.github.io/vellumplot/reference/mark_violin.md)
  and
  [`mark_dotplot()`](https://r-vellum.github.io/vellumplot/reference/mark_violin.md)
  add density-shape marks.

## vellumplot 0.1.1

- [`plot_provenance()`](https://r-vellum.github.io/vellumplot/reference/plot_provenance.md)
  returns the compiled scene’s provenance table.

- Provenance rows are refined per element for line, area, ribbon, step,
  text and boxplot marks.

## vellumplot 0.1.0

- Initial release: a declarative, pipe-first grammar of graphics
  compiled to a `vellum` scene.

- [`vplot()`](https://r-vellum.github.io/vellumplot/reference/vplot.md)
  starts a plot; printing it draws to the active device and
  [`render_plot()`](https://r-vellum.github.io/vellumplot/reference/render_plot.md)
  writes a file, with `dpi` control.

- Marks: points, lines, rules, bars, areas, ribbons, steps, intervals,
  segments, box plots, tiles, rasters, 2-D bins, hexes, text, labels,
  pies.

- Stats: histograms, smooths, densities and summaries, with
  [`after_stat()`](https://r-vellum.github.io/vellumplot/reference/after_stat.md).

- Continuous, log, discrete, colour and size scales, axes, and legends
  that stack, merge and match the mark’s glyph.

- [`facet_wrap()`](https://r-vellum.github.io/vellumplot/reference/facet_wrap.md)
  and
  [`facet_grid()`](https://r-vellum.github.io/vellumplot/reference/facet_wrap.md)
  with free or shared scales.

- Stack, dodge, fill and jitter positions.

- [`mark_datashade()`](https://r-vellum.github.io/vellumplot/reference/mark_datashade.md)
  and `mark_point(auto = TRUE)` for large point clouds.

- Cartesian, flipped, fixed and polar coordinate systems.

- [`theme_gray()`](https://r-vellum.github.io/vellumplot/reference/theme_gray.md),
  [`theme_minimal()`](https://r-vellum.github.io/vellumplot/reference/theme_gray.md),
  [`theme_bw()`](https://r-vellum.github.io/vellumplot/reference/theme_gray.md),
  [`theme_classic()`](https://r-vellum.github.io/vellumplot/reference/theme_gray.md),
  [`theme_void()`](https://r-vellum.github.io/vellumplot/reference/theme_gray.md),
  [`theme_cyberpunk()`](https://r-vellum.github.io/vellumplot/reference/theme_gray.md),
  [`theme_sketch()`](https://r-vellum.github.io/vellumplot/reference/theme_sketch.md)
  and
  [`theme()`](https://r-vellum.github.io/vellumplot/reference/theme_gray.md).

- Effects
  ([`glow()`](https://r-vellum.github.io/vellumplot/reference/glow.md),
  [`outline()`](https://r-vellum.github.io/vellumplot/reference/outline.md),
  [`shadow()`](https://r-vellum.github.io/vellumplot/reference/shadow.md)),
  gradient fills,
  [`sketch()`](https://r-vellum.github.io/vellumplot/reference/vl_sketch.md)
  rendering and `blend =` modes.

- [`hconcat()`](https://r-vellum.github.io/vellumplot/reference/concat.md),
  [`vconcat()`](https://r-vellum.github.io/vellumplot/reference/concat.md),
  [`concat()`](https://r-vellum.github.io/vellumplot/reference/concat.md),
  [`wrap_plots()`](https://r-vellum.github.io/vellumplot/reference/concat.md),
  [`inset()`](https://r-vellum.github.io/vellumplot/reference/inset.md),
  [`compose_annotation()`](https://r-vellum.github.io/vellumplot/reference/compose_annotation.md)
  and
  [`repeat_()`](https://r-vellum.github.io/vellumplot/reference/repeat_.md)
  compose plots.

- [`mark_sf()`](https://r-vellum.github.io/vellumplot/reference/mark_sf.md)
  and
  [`coord_sf()`](https://r-vellum.github.io/vellumplot/reference/coord_sf.md)
  draw maps; binned colour scales for choropleths.

- [`vgraph()`](https://r-vellum.github.io/vellumplot/reference/vgraph.md),
  [`mark_edges()`](https://r-vellum.github.io/vellumplot/reference/mark_graph.md),
  [`mark_nodes()`](https://r-vellum.github.io/vellumplot/reference/mark_graph.md),
  [`mark_node_text()`](https://r-vellum.github.io/vellumplot/reference/mark_graph.md)
  and
  [`scale_edge_width()`](https://r-vellum.github.io/vellumplot/reference/scale_edge_width.md)
  draw networks.

- Interactivity declarations (`data_id`, `tooltip`, `hover_group`,
  `hover_color`, `selected_color`) and keyed legends, inert on static
  renders.

- Every mark carries a stable id and provenance back to its data rows.
