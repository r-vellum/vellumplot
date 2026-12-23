# case 02: container=single facet=wrap legend=right sec=x coord=fixed marginal=none inset=panel xlab=long page=mid titles=titles interact=keys anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=single facet=wrap legend=right sec=x coord=fixed marginal=none inset=panel xlab=long page=mid titles=titles interact=keys anim=none
      warning: Not enough room for the panels: left out the cell captions, cell subtitles, cell titles, cell secondary x axes, cell x-axis titles, cell x tick labels (with their ticks), inset title, inset x-axis title, inset x tick labels (with their ticks), inset y-axis title, and inset y tick labels (with their ticks).
      ! The panels still have almost no room.
      i Make the plot (or its composition cell) taller, or the inset larger, to keep them.
      cell-1-plot
        cell-1-plot-background
        cell-1-panel-area
          cell-1-panel-1-1 {layer-1-point-g1}
          cell-1-panel-1-2 {layer-1-point-g2}
          cell-1-panel-1-3 {layer-1-point-g3}
          cell-1-axis-y-2
          cell-1-strip-1-1
          cell-1-strip-1-2
          cell-1-strip-1-3
          cell-1-axis-title-y
          cell-1-legend
          cell-1-inset-1
            cell-1-inset-1-plot
              cell-1-inset-1-plot-background
              cell-1-inset-1-panel-area
                cell-1-inset-1-panel-1-1 {layer-1-bar-g4}
      pan: cell-1-panel-1-1, cell-1-panel-1-2, cell-1-panel-1-3, cell-1-inset-1-panel-1-1
      text cell-1-strip-1-1: 3
      text cell-1-strip-1-2: 4
      text cell-1-strip-1-3: 5
      text cell-1-axis-title-y: mpg
      text cell-1-legend: cyl_f | 4 | 6 | 8
      key cell-1 (32)
      key legend:color (3)
      model cell-1-plot-background (no meta)
      model cell-1-panel-1-1 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
      model cell-1-panel-1-2 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
      model cell-1-panel-1-3 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
      model cell-1-axis-y-2 (no meta)
      model cell-1-strip-1-1 (no meta)
      model cell-1-strip-1-2 (no meta)
      model cell-1-strip-1-3 (no meta)
      model cell-1-legend (no meta)
      model cell-1-inset-1-plot-background (no meta)
      model cell-1-inset-1-panel-1-1 cell=cell-1:inset-1 cartesian=TRUE
        x: continuous identity aes=x data=[8.72143, 35.5786] grid=TRUE/TRUE
        y: continuous identity aes=y data=[0, 8] grid=TRUE/TRUE
      meta cell-1: legend=32 join=32
      meta legend:color: legend_for=3 tooltip=3
      lint scales: cell-1-inset-1 none; (plot) color(3)

# case 03: container=single facet=grid legend=bottom sec=y coord=sf marginal=none inset=plot xlab=short page=short titles=tags interact=selection anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=single facet=grid legend=bottom sec=y coord=sf marginal=none inset=plot xlab=short page=short titles=tags interact=selection anim=none
      note: secondary axes left out: a map rejects them (VP-259)
      warning: Not enough height for the panels: left out the cell x-axis titles, cell x tick labels (with their ticks), cell legends, inset title, inset x-axis title, and inset x tick labels (with their ticks).
      ! The panels still have almost no room.
      i Make the plot (or its composition cell) taller, or the inset taller, to keep them.
      cell-1-plot
        cell-1-plot-background
        cell-1-panel-area
          cell-1-panel-1-1 {layer-1-sf-g1, layer-1-sf-g2, layer-1-sf-g3, layer-1-sf-g4}
          cell-1-panel-1-2 {layer-1-sf-g5, layer-1-sf-g6, layer-1-sf-g7, layer-1-sf-g8}
          cell-1-panel-1-3 {layer-1-sf-g9, layer-1-sf-g10, layer-1-sf-g11, layer-1-sf-g12}
          cell-1-panel-2-1 {layer-1-sf-g13, layer-1-sf-g14, layer-1-sf-g15, layer-1-sf-g16}
          cell-1-panel-2-2 {layer-1-sf-g17, layer-1-sf-g18, layer-1-sf-g19, layer-1-sf-g20}
          cell-1-panel-2-3 {layer-1-sf-g21, layer-1-sf-g22, layer-1-sf-g23, layer-1-sf-g24}
          cell-1-axis-y-3
          cell-1-axis-y-5
          cell-1-strip-col-1
          cell-1-strip-col-2
          cell-1-strip-col-3
          cell-1-strip-row-1
          cell-1-strip-row-2
          cell-1-axis-title-y
          cell-1-inset-1
            cell-1-inset-1-plot
              cell-1-inset-1-plot-background
              cell-1-inset-1-panel-area
                cell-1-inset-1-panel-1-1 {layer-1-bar-g25}
                cell-1-inset-1-axis-y-1
                cell-1-inset-1-axis-title-y
      pan: cell-1-panel-1-1, cell-1-panel-1-2, cell-1-panel-1-3, cell-1-panel-2-1, cell-1-panel-2-2, cell-1-panel-2-3, cell-1-inset-1-panel-1-1
      text cell-1-panel-1-1: 82°W | 81°W | 80°W | 79°W | 78°W | 77°W | 76°W | 35.8°N | 36°N | 36.2°N | 36.4°N | 36.6°N
      text cell-1-panel-1-2: 82°W | 81°W | 80°W | 79°W | 78°W | 77°W | 76°W | 35.8°N | 36°N | 36.2°N | 36.4°N | 36.6°N
      text cell-1-panel-1-3: 82°W | 81°W | 80°W | 79°W | 78°W | 77°W | 76°W | 35.8°N | 36°N | 36.2°N | 36.4°N | 36.6°N
      text cell-1-panel-2-1: 82°W | 81°W | 80°W | 79°W | 78°W | 77°W | 76°W | 35.8°N | 36°N | 36.2°N | 36.4°N | 36.6°N
      text cell-1-panel-2-2: 82°W | 81°W | 80°W | 79°W | 78°W | 77°W | 76°W | 35.8°N | 36°N | 36.2°N | 36.4°N | 36.6°N
      text cell-1-panel-2-3: 82°W | 81°W | 80°W | 79°W | 78°W | 77°W | 76°W | 35.8°N | 36°N | 36.2°N | 36.4°N | 36.6°N
      text cell-1-strip-col-1: a
      text cell-1-strip-col-2: b
      text cell-1-strip-col-3: c
      text cell-1-strip-row-1: north
      text cell-1-strip-row-2: south
      text cell-1-axis-title-y: y
      text cell-1-panel-area: A
      text cell-1-inset-1-axis-title-y: count
      key cell-1:p1-1:l1 (4)
      key cell-1:p1-2:l1 (4)
      key cell-1:p1-3:l1 (4)
      key cell-1:p2-1:l1 (4)
      key cell-1:p2-2:l1 (4)
      key cell-1:p2-3:l1 (4)
      model cell-1-plot-background (no meta)
      model cell-1-panel-1-1 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=x data=[-82.0778, -75.7732] grid=TRUE/TRUE
        y: continuous identity aes=y data=[35.8155, 36.5896] grid=TRUE/TRUE
      model cell-1-panel-1-2 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=x data=[-82.0778, -75.7732] grid=TRUE/TRUE
        y: continuous identity aes=y data=[35.8155, 36.5896] grid=TRUE/TRUE
      model cell-1-panel-1-3 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=x data=[-82.0778, -75.7732] grid=TRUE/TRUE
        y: continuous identity aes=y data=[35.8155, 36.5896] grid=TRUE/TRUE
      model cell-1-panel-2-1 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=x data=[-82.0778, -75.7732] grid=TRUE/TRUE
        y: continuous identity aes=y data=[35.8155, 36.5896] grid=TRUE/TRUE
      model cell-1-panel-2-2 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=x data=[-82.0778, -75.7732] grid=TRUE/TRUE
        y: continuous identity aes=y data=[35.8155, 36.5896] grid=TRUE/TRUE
      model cell-1-panel-2-3 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=x data=[-82.0778, -75.7732] grid=TRUE/TRUE
        y: continuous identity aes=y data=[35.8155, 36.5896] grid=TRUE/TRUE
      model cell-1-axis-y-3 (no meta)
      model cell-1-axis-y-5 (no meta)
      model cell-1-strip-col-1 (no meta)
      model cell-1-strip-col-2 (no meta)
      model cell-1-strip-col-3 (no meta)
      model cell-1-strip-row-1 (no meta)
      model cell-1-strip-row-2 (no meta)
      model cell-1-inset-1-plot-background (no meta)
      model cell-1-inset-1-panel-1-1 cell=cell-1:inset-1 cartesian=TRUE
        x: continuous identity aes=x data=[8.72143, 35.5786] grid=TRUE/TRUE
        y: continuous identity aes=y data=[0, 8] grid=TRUE/TRUE
      model cell-1-inset-1-axis-y-1 (no meta)
      meta cell-1:p1-1:l1: legend=4 cond=4 join=4
      meta cell-1:p1-2:l1: legend=4 cond=4 join=4
      meta cell-1:p1-3:l1: legend=4 cond=4 join=4
      meta cell-1:p2-1:l1: legend=4 cond=4 join=4
      meta cell-1:p2-2:l1: legend=4 cond=4 join=4
      meta cell-1:p2-3:l1: legend=4 cond=4 join=4
      cond: pick:fill
      lint scales: cell-1-inset-1 none; (plot) fill(3)

# case 04: container=hconcat facet=none legend=right sec=y coord=cartesian marginal=none inset=none xlab=long page=narrow titles=tags interact=tooltip anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=hconcat facet=none legend=right sec=y coord=cartesian marginal=none inset=none xlab=long page=narrow titles=tags interact=tooltip anim=none
      warning: Not enough width for the panels: left out the cell secondary y axes, cell y-axis titles, and cell y tick labels (with their ticks).
      i Make the plot (or its composition cell) wider to keep them.
      cell-1-panel-1-1 {layer-1-point-g1}
      cell-1-axis-x-3
      cell-1-axis-title-x
      cell-1-legend
      cell-2-panel-1-1 {layer-1-point-g2}
      cell-2-axis-x-8
      cell-2-axis-title-x
      cell-2-legend
      pan: cell-1-panel-1-1, cell-2-panel-1-1
      text cell-1-axis-title-x: wt
      text cell-1-legend: cyl_f | 4 | 6 | 8
      text cell-2-axis-title-x: hp
      text cell-2-legend: cyl_f | 4 | 6 | 8
      text <root>: A | B
      key cell-1:p1-1:l1 (32)
      key cell-2:p1-1:l1 (32)
      key legend:color (6)
      model cell-1-panel-1-1 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
      model cell-1-axis-x-3 (no meta)
      model cell-1-legend (no meta)
      model cell-2-panel-1-1 cell=cell-2 cartesian=TRUE
        x: continuous identity aes=x data=[52, 335] grid=TRUE/TRUE
        y: continuous identity aes=y data=[14.5, 22.9] grid=TRUE/TRUE
      model cell-2-axis-x-8 (no meta)
      model cell-2-legend (no meta)
      meta cell-1:p1-1:l1: tooltip=32 legend=32 join=32
      meta cell-2:p1-1:l1: tooltip=32 legend=32 join=32
      meta legend:color: tooltip=6 legend_for=6
      lint scales: cell-1 color(3); cell-2 color(3)

# case 05: container=vconcat facet=none legend=bottom sec=x coord=cartesian marginal=none inset=none xlab=short page=mid titles=titles interact=selection anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=vconcat facet=none legend=bottom sec=x coord=cartesian marginal=none inset=none xlab=short page=mid titles=titles interact=selection anim=none
      warning: Not enough height for the panels: left out the figure caption, figure subtitle, figure title, cell secondary x axes, cell x-axis titles, cell x tick labels (with their ticks), and cell legends.
      i Make the plot (or its composition cell) taller to keep them.
      cell-1-panel-1-1 {layer-1-point-g1}
      cell-1-axis-y-4
      cell-1-axis-title-y
      cell-2-panel-1-1 {layer-1-point-g2}
      cell-2-axis-y-12
      cell-2-axis-title-y
      pan: cell-1-panel-1-1, cell-2-panel-1-1
      text cell-1-axis-title-y: mpg
      text cell-2-axis-title-y: qsec
      key cell-1:p1-1:l1 (32)
      key cell-2:p1-1:l1 (32)
      model cell-1-panel-1-1 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
      model cell-1-axis-y-4 (no meta)
      model cell-2-panel-1-1 cell=cell-2 cartesian=TRUE
        x: continuous identity aes=x data=[52, 335] grid=TRUE/TRUE
        y: continuous identity aes=y data=[14.5, 22.9] grid=TRUE/TRUE
      model cell-2-axis-y-12 (no meta)
      meta cell-1:p1-1:l1: legend=32 cond=32 join=32
      meta cell-2:p1-1:l1: legend=32 cond=32 join=32
      cond: cell-1:pick:color, cell-2:pick:color
      lint scales: cell-1 color(3); cell-2 color(3)

# case 06: container=fallback facet=none legend=inside sec=both coord=fixed marginal=none inset=plot xlab=short page=narrow titles=none interact=keys anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=fallback facet=none legend=inside sec=both coord=fixed marginal=none inset=plot xlab=short page=narrow titles=none interact=keys anim=none
      warning: Not enough room for the panels: left out the cell secondary y axes, cell y-axis titles, cell y tick labels (with their ticks), inset title, inset y-axis title, inset y tick labels (with their ticks), and inset x-axis title.
      ! The panels still have almost no room.
      i Make the plot (or its composition cell) wider, or the inset larger, to keep them.
      cell-1-plot
        cell-1-plot-background
        cell-1-panel-area
          cell-1-panel-1-1 {layer-1-point-g1}
          cell-1-axis-y-3
          cell-1-axis-x-3
          cell-1-axis-x2-3
          cell-1-axis-title-y
          cell-1-axis-title-x
          cell-1-axis-title-x2
          cell-1-legend-inside-anchor
            cell-1-legend
          cell-1-inset-1
            cell-1-inset-1-plot
              cell-1-inset-1-plot-background
              cell-1-inset-1-panel-area
                cell-1-inset-1-panel-1-1 {layer-1-bar-g2}
                cell-1-inset-1-axis-x-3
      cell-2-plot
        cell-2-plot-background
        cell-2-panel-area
          cell-2-panel-1-1 {layer-1-point-g3}
          cell-2-panel-1-2 {layer-1-point-g4}
          cell-2-panel-2-1 {layer-1-point-g5}
          cell-2-axis-x-3
          cell-2-axis-x-5
          cell-2-axis-x2-3
          cell-2-axis-x2-5
          cell-2-strip-1-1
          cell-2-strip-1-2
          cell-2-strip-2-1
          cell-2-axis-title-x
          cell-2-axis-title-x2
          cell-2-legend-inside-anchor
            cell-2-legend
      pan: cell-1-panel-1-1, cell-1-inset-1-panel-1-1, cell-2-panel-1-1, cell-2-panel-1-2, cell-2-panel-2-1
      text cell-1-axis-title-y: mpg
      text cell-1-axis-title-x: wt
      text cell-1-axis-title-x2: twice
      text cell-1-legend: cyl_f | 4 | 6 | 8
      text cell-2-strip-1-1: 3
      text cell-2-strip-1-2: 4
      text cell-2-strip-2-1: 5
      text cell-2-axis-title-x: hp
      text cell-2-axis-title-x2: twice
      text cell-2-legend: cyl_f | 4 | 6 | 8
      key cell-1 (32)
      key cell-2 (32)
      key legend:color (6)
      model cell-1-plot-background (no meta)
      model cell-1-panel-1-1 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
      model cell-1-axis-y-3 (no meta)
      model cell-1-axis-x-3 (no meta)
      model cell-1-axis-x2-3 (no meta)
      model cell-1-legend (no meta)
      model cell-1-inset-1-plot-background (no meta)
      model cell-1-inset-1-panel-1-1 cell=cell-1:inset-1 cartesian=TRUE
        x: continuous identity aes=x data=[8.72143, 35.5786] grid=TRUE/TRUE
        y: continuous identity aes=y data=[0, 8] grid=TRUE/TRUE
      model cell-1-inset-1-axis-x-3 (no meta)
      model cell-2-plot-background (no meta)
      model cell-2-panel-1-1 cell=cell-2 cartesian=TRUE
        x: continuous identity aes=x data=[52, 335] grid=TRUE/TRUE
        y: continuous identity aes=y data=[14.5, 22.9] grid=TRUE/TRUE
      model cell-2-panel-1-2 cell=cell-2 cartesian=TRUE
        x: continuous identity aes=x data=[52, 335] grid=TRUE/TRUE
        y: continuous identity aes=y data=[14.5, 22.9] grid=TRUE/TRUE
      model cell-2-panel-2-1 cell=cell-2 cartesian=TRUE
        x: continuous identity aes=x data=[52, 335] grid=TRUE/TRUE
        y: continuous identity aes=y data=[14.5, 22.9] grid=TRUE/TRUE
      model cell-2-axis-x-3 (no meta)
      model cell-2-axis-x-5 (no meta)
      model cell-2-axis-x2-3 (no meta)
      model cell-2-axis-x2-5 (no meta)
      model cell-2-strip-1-1 (no meta)
      model cell-2-strip-1-2 (no meta)
      model cell-2-strip-2-1 (no meta)
      model cell-2-legend (no meta)
      meta cell-1: legend=32 join=32
      meta cell-2: legend=32 join=32
      meta legend:color: legend_for=6 tooltip=6
      lint scales: cell-1-inset-1 none; cell-1 color(3); cell-2 color(3)

# case 08: container=fallback facet=grid legend=right sec=none coord=flip marginal=none inset=none xlab=long page=short titles=titles interact=none anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=fallback facet=grid legend=right sec=none coord=flip marginal=none inset=none xlab=long page=short titles=titles interact=none anim=none
      warning: Not enough height for the panels: left out the figure caption, figure subtitle, figure title, cell horizontal axis titles, cell horizontal tick labels (with their ticks), and cell vertical tick labels (with their ticks).
      ! The panels still have almost no room.
      i Make the plot (or its composition cell) taller to keep them.
      cell-1-panel-1-1 {layer-1-point-g1}
      cell-1-panel-1-2 {layer-1-point-g2}
      cell-1-panel-1-3
      cell-1-panel-2-1
      cell-1-panel-2-2 {layer-1-point-g3}
      cell-1-panel-2-3 {layer-1-point-g4}
      cell-1-strip-col-1
      cell-1-strip-col-2
      cell-1-strip-col-3
      cell-1-strip-row-1
      cell-1-strip-row-2
      cell-1-axis-title-y
      cell-1-legend
      cell-2-panel-1-1 {layer-1-point-g5}
      cell-2-panel-1-2 {layer-1-point-g6}
      cell-2-panel-2-1 {layer-1-point-g7}
      cell-2-strip-1-1
      cell-2-strip-1-2
      cell-2-strip-2-1
      cell-2-axis-title-y
      cell-2-legend
      pan: cell-1-panel-1-1, cell-1-panel-1-2, cell-1-panel-1-3, cell-1-panel-2-1, cell-1-panel-2-2, cell-1-panel-2-3, cell-2-panel-1-1, cell-2-panel-1-2, cell-2-panel-2-1
      text cell-1-strip-col-1: 3
      text cell-1-strip-col-2: 4
      text cell-1-strip-col-3: 5
      text cell-1-strip-row-1: 0
      text cell-1-strip-row-2: 1
      text cell-1-axis-title-y: wt
      text cell-1-legend: cyl_f | 4 | 6 | 8
      text cell-2-strip-1-1: 3
      text cell-2-strip-1-2: 4
      text cell-2-strip-2-1: 5
      text cell-2-axis-title-y: hp
      text cell-2-legend: cyl_f | 4 | 6 | 8
      model cell-1-panel-1-1 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
        y: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
      model cell-1-panel-1-2 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
        y: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
      model cell-1-panel-1-3 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
        y: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
      model cell-1-panel-2-1 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
        y: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
      model cell-1-panel-2-2 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
        y: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
      model cell-1-panel-2-3 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
        y: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
      model cell-1-strip-col-1 (no meta)
      model cell-1-strip-col-2 (no meta)
      model cell-1-strip-col-3 (no meta)
      model cell-1-strip-row-1 (no meta)
      model cell-1-strip-row-2 (no meta)
      model cell-1-legend (no meta)
      model cell-2-panel-1-1 cell=cell-2 cartesian=TRUE
        x: continuous identity aes=y data=[14.5, 22.9] grid=TRUE/TRUE
        y: continuous identity aes=x data=[52, 335] grid=TRUE/TRUE
      model cell-2-panel-1-2 cell=cell-2 cartesian=TRUE
        x: continuous identity aes=y data=[14.5, 22.9] grid=TRUE/TRUE
        y: continuous identity aes=x data=[52, 335] grid=TRUE/TRUE
      model cell-2-panel-2-1 cell=cell-2 cartesian=TRUE
        x: continuous identity aes=y data=[14.5, 22.9] grid=TRUE/TRUE
        y: continuous identity aes=x data=[52, 335] grid=TRUE/TRUE
      model cell-2-strip-1-1 (no meta)
      model cell-2-strip-1-2 (no meta)
      model cell-2-strip-2-1 (no meta)
      model cell-2-legend (no meta)
      lint scales: cell-1 color(3); cell-2 color(3)

# case 09: container=indep facet=none legend=collect sec=none coord=polar marginal=none inset=panel xlab=short page=short titles=tags interact=tooltip anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=indep facet=none legend=collect sec=none coord=polar marginal=none inset=panel xlab=short page=short titles=tags interact=tooltip anim=none
      warning: Not enough room for the panels: left out the inset title, inset x-axis title, inset x tick labels (with their ticks), inset y-axis title, inset y tick labels (with their ticks), and cell angle and radius labels.
      ! The panels still have almost no room.
      i Make the inset larger, or the plot (or its composition cell) larger, to keep them.
      cell-1-plot
        cell-1-plot-background
        cell-1-panel-area
          cell-1-panel-1-1 {layer-1-point-g1}
          cell-1-inset-1
            cell-1-inset-1-plot
              cell-1-inset-1-plot-background
              cell-1-inset-1-panel-area
                cell-1-inset-1-panel-1-1 {layer-1-bar-g2}
      cell-2-plot
        cell-2-plot-background
        cell-2-panel-area
          cell-2-panel-1-1 {layer-1-point-g3}
      legend
      pan: cell-1-inset-1-panel-1-1
      text <root>: A | B
      text cell-1-panel-1-1: 2 | 3 | 4 | 5 | 15 | 30
      text legend: cyl_f | 4 | 6 | 8
      key cell-1:p1-1:l1 (32)
      key cell-2:p1-1:l1 (32)
      key legend:color (3)
      model cell-1-plot-background (no meta)
      model cell-1-panel-1-1 (no meta)
      model cell-1-inset-1-plot-background (no meta)
      model cell-1-inset-1-panel-1-1 cell=cell-1:inset-1 cartesian=TRUE
        x: continuous identity aes=x data=[8.72143, 35.5786] grid=TRUE/TRUE
        y: continuous identity aes=y data=[0, 8] grid=TRUE/TRUE
      model cell-2-plot-background (no meta)
      model cell-2-panel-1-1 (no meta)
      model legend (no meta)
      meta cell-1:p1-1:l1: tooltip=32 legend=32 join=32
      meta cell-2:p1-1:l1: tooltip=32 legend=32 join=32
      meta legend:color: tooltip=3 legend_for=3
      lint scales: cell-1-inset-1 none; cell-1 color(3); cell-2 color(3)
      lint legends: legend(3)

# case 10: container=indep facet=wrap legend=bottom sec=both coord=cartesian marginal=none inset=none xlab=long page=normal titles=titles interact=keys anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=indep facet=wrap legend=bottom sec=both coord=cartesian marginal=none inset=none xlab=long page=normal titles=titles interact=keys anim=none
      cell-1-plot
        cell-1-plot-background
        cell-1-panel-area
          cell-1-panel-1-1 {layer-1-point-g1}
          cell-1-panel-1-2 {layer-1-point-g2}
          cell-1-panel-1-3 {layer-1-point-g3}
          cell-1-axis-y-4
          cell-1-axis-x-3
          cell-1-axis-x-5
          cell-1-axis-x-7
          cell-1-axis-y2-4
          cell-1-axis-x2-3
          cell-1-axis-x2-5
          cell-1-axis-x2-7
          cell-1-strip-1-1
          cell-1-strip-1-2
          cell-1-strip-1-3
          cell-1-axis-title-y
          cell-1-axis-title-x
          cell-1-axis-title-y2
          cell-1-axis-title-x2
          cell-1-legend
      cell-2-plot
        cell-2-plot-background
        cell-2-panel-area
          cell-2-panel-1-1 {layer-1-point-g4}
          cell-2-axis-y-3
          cell-2-axis-x-3
          cell-2-axis-y2-3
          cell-2-axis-x2-3
          cell-2-axis-title-y
          cell-2-axis-title-x
          cell-2-axis-title-y2
          cell-2-axis-title-x2
          cell-2-legend
      pan: cell-1-panel-1-1, cell-1-panel-1-2, cell-1-panel-1-3, cell-2-panel-1-1
      text <root>: A title | A subtitle | A caption
      text cell-1-strip-1-1: 3
      text cell-1-strip-1-2: 4
      text cell-1-strip-1-3: 5
      text cell-1-axis-title-y: mpg
      text cell-1-axis-title-x: wt
      text cell-1-axis-title-y2: mpg
      text cell-1-axis-title-x2: twice
      text cell-1-legend: cyl_f | 4 | 6 | 8
      text cell-2-axis-title-y: qsec
      text cell-2-axis-title-x: hp
      text cell-2-axis-title-y2: qsec
      text cell-2-axis-title-x2: twice
      text cell-2-legend: cyl_f | 4 | 6 | 8
      key cell-1 (32)
      key cell-2 (32)
      key legend:color (6)
      model cell-1-plot-background (no meta)
      model cell-1-panel-1-1 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
      model cell-1-panel-1-2 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
      model cell-1-panel-1-3 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
      model cell-1-axis-y-4 (no meta)
      model cell-1-axis-x-3 (no meta)
      model cell-1-axis-x-5 (no meta)
      model cell-1-axis-x-7 (no meta)
      model cell-1-axis-y2-4 (no meta)
      model cell-1-axis-x2-3 (no meta)
      model cell-1-axis-x2-5 (no meta)
      model cell-1-axis-x2-7 (no meta)
      model cell-1-strip-1-1 (no meta)
      model cell-1-strip-1-2 (no meta)
      model cell-1-strip-1-3 (no meta)
      model cell-1-legend (no meta)
      model cell-2-plot-background (no meta)
      model cell-2-panel-1-1 cell=cell-2 cartesian=TRUE
        x: continuous identity aes=x data=[52, 335] grid=TRUE/TRUE
        y: continuous identity aes=y data=[14.5, 22.9] grid=TRUE/TRUE
      model cell-2-axis-y-3 (no meta)
      model cell-2-axis-x-3 (no meta)
      model cell-2-axis-y2-3 (no meta)
      model cell-2-axis-x2-3 (no meta)
      model cell-2-legend (no meta)
      meta cell-1: legend=32 join=32
      meta cell-2: legend=32 join=32
      meta legend:color: legend_for=6 tooltip=6
      lint scales: cell-1 color(3); cell-2 color(3)

# case 11: container=indep facet=grid legend=none sec=x coord=fixed marginal=none inset=plot xlab=long page=normal titles=tags interact=tooltip anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=indep facet=grid legend=none sec=x coord=fixed marginal=none inset=plot xlab=long page=normal titles=tags interact=tooltip anim=none
      warning: Not enough room for the panels: left out the cell secondary x tick labels (with their ticks), cell x tick labels (with their ticks), cell y-axis titles, cell y tick labels (with their ticks), inset title, and inset y-axis title.
      ! The panels still have almost no room.
      i Make the plot (or its composition cell) wider, or the inset larger, to keep them.
      cell-1-plot
        cell-1-plot-background
        cell-1-panel-area
          cell-1-panel-1-1 {layer-1-point-g1}
          cell-1-panel-1-2 {layer-1-point-g2}
          cell-1-panel-1-3
          cell-1-panel-2-1
          cell-1-panel-2-2 {layer-1-point-g3}
          cell-1-panel-2-3 {layer-1-point-g4}
          cell-1-axis-y-4
          cell-1-axis-y-6
          cell-1-strip-col-1
          cell-1-strip-col-2
          cell-1-strip-col-3
          cell-1-strip-row-1
          cell-1-strip-row-2
          cell-1-axis-title-y
          cell-1-axis-title-x
          cell-1-axis-title-x2
          cell-1-inset-1
            cell-1-inset-1-plot
              cell-1-inset-1-plot-background
              cell-1-inset-1-panel-area
                cell-1-inset-1-panel-1-1 {layer-1-bar-g5}
                cell-1-inset-1-axis-y-1
                cell-1-inset-1-axis-x-3
                cell-1-inset-1-axis-title-x
      cell-2-plot
        cell-2-plot-background
        cell-2-panel-area
          cell-2-panel-1-1 {layer-1-point-g6}
          cell-2-axis-x-3
          cell-2-axis-x2-3
          cell-2-axis-title-x
          cell-2-axis-title-x2
      pan: cell-1-panel-1-1, cell-1-panel-1-2, cell-1-panel-1-3, cell-1-panel-2-1, cell-1-panel-2-2, cell-1-panel-2-3, cell-1-inset-1-panel-1-1, cell-2-panel-1-1
      text <root>: A | B
      text cell-1-strip-col-1: 3
      text cell-1-strip-col-2: 4
      text cell-1-strip-col-3: 5
      text cell-1-strip-row-1: 0
      text cell-1-strip-row-2: 1
      text cell-1-axis-title-y: mpg
      text cell-1-axis-title-x: wt
      text cell-1-axis-title-x2: twice
      text cell-1-inset-1-axis-title-x: mpg
      text cell-2-axis-title-x: hp
      text cell-2-axis-title-x2: twice
      key cell-1:p1-1:l1 (15)
      key cell-1:p1-2:l1 (4)
      key cell-1:p2-2:l1 (8)
      key cell-1:p2-3:l1 (5)
      key cell-2:p1-1:l1 (32)
      model cell-1-plot-background (no meta)
      model cell-1-panel-1-1 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
      model cell-1-panel-1-2 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
      model cell-1-panel-1-3 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
      model cell-1-panel-2-1 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
      model cell-1-panel-2-2 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
      model cell-1-panel-2-3 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
      model cell-1-axis-y-4 (no meta)
      model cell-1-axis-y-6 (no meta)
      model cell-1-strip-col-1 (no meta)
      model cell-1-strip-col-2 (no meta)
      model cell-1-strip-col-3 (no meta)
      model cell-1-strip-row-1 (no meta)
      model cell-1-strip-row-2 (no meta)
      model cell-1-inset-1-plot-background (no meta)
      model cell-1-inset-1-panel-1-1 cell=cell-1:inset-1 cartesian=TRUE
        x: continuous identity aes=x data=[8.72143, 35.5786] grid=TRUE/TRUE
        y: continuous identity aes=y data=[0, 8] grid=TRUE/TRUE
      model cell-1-inset-1-axis-y-1 (no meta)
      model cell-1-inset-1-axis-x-3 (no meta)
      model cell-2-plot-background (no meta)
      model cell-2-panel-1-1 cell=cell-2 cartesian=TRUE
        x: continuous identity aes=x data=[52, 335] grid=TRUE/TRUE
        y: continuous identity aes=y data=[14.5, 22.9] grid=TRUE/TRUE
      model cell-2-axis-x-3 (no meta)
      model cell-2-axis-x2-3 (no meta)
      meta cell-1:p1-1:l1: tooltip=15 legend=15 join=15
      meta cell-1:p1-2:l1: tooltip=4 legend=4 join=4
      meta cell-1:p2-2:l1: tooltip=8 legend=8 join=8
      meta cell-1:p2-3:l1: tooltip=5 legend=5 join=5
      meta cell-2:p1-1:l1: tooltip=32 legend=32 join=32
      lint scales: cell-1-inset-1 none; cell-1 color(3); cell-2 color(3)

# case 12: container=nested facet=none legend=nested_collect sec=none coord=sf marginal=none inset=none xlab=short page=mid titles=none interact=tooltip anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=nested facet=none legend=nested_collect sec=none coord=sf marginal=none inset=none xlab=short page=mid titles=none interact=tooltip anim=none
      warning: Not enough height for the panels: left out the cell x-axis titles.
      i Make the plot (or its composition cell) taller to keep them.
      cell-1-plot
        cell-1-plot-background
        cell-1-panel-area
          cell-1-panel-1-1 {layer-1-sf-g1, layer-1-sf-g2, layer-1-sf-g3, layer-1-sf-g4, layer-1-sf-g5, layer-1-sf-g6, layer-1-sf-g7, layer-1-sf-g8, layer-1-sf-g9, layer-1-sf-g10, layer-1-sf-g11, layer-1-sf-g12, layer-1-sf-g13, layer-1-sf-g14, layer-1-sf-g15, layer-1-sf-g16, layer-1-sf-g17, layer-1-sf-g18, layer-1-sf-g19, layer-1-sf-g20, layer-1-sf-g21, layer-1-sf-g22, layer-1-sf-g23, layer-1-sf-g24}
          cell-1-axis-y-1
          cell-1-axis-x-3
          cell-1-axis-title-y
      cell-2-plot
        cell-2-plot-background
        cell-2-panel-area
          cell-2-panel-1-1 {layer-1-sf-g25, layer-1-sf-g26, layer-1-sf-g27, layer-1-sf-g28, layer-1-sf-g29, layer-1-sf-g30, layer-1-sf-g31, layer-1-sf-g32, layer-1-sf-g33, layer-1-sf-g34, layer-1-sf-g35, layer-1-sf-g36, layer-1-sf-g37, layer-1-sf-g38, layer-1-sf-g39, layer-1-sf-g40, layer-1-sf-g41, layer-1-sf-g42, layer-1-sf-g43, layer-1-sf-g44, layer-1-sf-g45, layer-1-sf-g46, layer-1-sf-g47, layer-1-sf-g48}
          cell-2-axis-y-1
          cell-2-axis-x-3
          cell-2-axis-title-y
      comp-1-legend
      cell-3-plot
        cell-3-plot-background
        cell-3-panel-area
          cell-3-panel-1-1 {layer-1-sf-g49, layer-1-sf-g50, layer-1-sf-g51, layer-1-sf-g52, layer-1-sf-g53, layer-1-sf-g54, layer-1-sf-g55, layer-1-sf-g56, layer-1-sf-g57, layer-1-sf-g58, layer-1-sf-g59, layer-1-sf-g60, layer-1-sf-g61, layer-1-sf-g62, layer-1-sf-g63, layer-1-sf-g64, layer-1-sf-g65, layer-1-sf-g66, layer-1-sf-g67, layer-1-sf-g68, layer-1-sf-g69, layer-1-sf-g70, layer-1-sf-g71, layer-1-sf-g72}
          cell-3-axis-y-1
          cell-3-axis-x-3
          cell-3-axis-title-y
      cell-4-plot
        cell-4-plot-background
        cell-4-panel-area
          cell-4-panel-1-1 {layer-1-sf-g73, layer-1-sf-g74, layer-1-sf-g75, layer-1-sf-g76, layer-1-sf-g77, layer-1-sf-g78, layer-1-sf-g79, layer-1-sf-g80, layer-1-sf-g81, layer-1-sf-g82, layer-1-sf-g83, layer-1-sf-g84, layer-1-sf-g85, layer-1-sf-g86, layer-1-sf-g87, layer-1-sf-g88, layer-1-sf-g89, layer-1-sf-g90, layer-1-sf-g91, layer-1-sf-g92, layer-1-sf-g93, layer-1-sf-g94, layer-1-sf-g95, layer-1-sf-g96}
          cell-4-axis-y-1
          cell-4-axis-x-3
          cell-4-axis-title-y
      comp-2-legend
      pan: cell-1-panel-1-1, cell-2-panel-1-1, cell-3-panel-1-1, cell-4-panel-1-1
      text cell-1-panel-1-1: 82°W | 81°W | 80°W | 79°W | 78°W | 77°W | 76°W | 35.8°N | 36°N | 36.2°N | 36.4°N | 36.6°N
      text cell-1-axis-title-y: y
      text cell-2-panel-1-1: 82°W | 81°W | 80°W | 79°W | 78°W | 77°W | 76°W | 35.8°N | 36°N | 36.2°N | 36.4°N | 36.6°N
      text cell-2-axis-title-y: y
      text comp-1-legend: grp | a | b | c
      text cell-3-panel-1-1: 82°W | 81°W | 80°W | 79°W | 78°W | 77°W | 76°W | 35.8°N | 36°N | 36.2°N | 36.4°N | 36.6°N
      text cell-3-axis-title-y: y
      text cell-4-panel-1-1: 82°W | 81°W | 80°W | 79°W | 78°W | 77°W | 76°W | 35.8°N | 36°N | 36.2°N | 36.4°N | 36.6°N
      text cell-4-axis-title-y: y
      text comp-2-legend: grp | a | b | c
      key cell-1:p1-1:l1 (24)
      key cell-2:p1-1:l1 (24)
      key cell-3:p1-1:l1 (24)
      key cell-4:p1-1:l1 (24)
      key legend:fill (6)
      model cell-1-plot-background (no meta)
      model cell-1-panel-1-1 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=x data=[-82.0778, -75.7732] grid=TRUE/TRUE
        y: continuous identity aes=y data=[35.8155, 36.5896] grid=TRUE/TRUE
      model cell-1-axis-y-1 (no meta)
      model cell-1-axis-x-3 (no meta)
      model cell-2-plot-background (no meta)
      model cell-2-panel-1-1 cell=cell-2 cartesian=TRUE
        x: continuous identity aes=x data=[-82.0778, -75.7732] grid=TRUE/TRUE
        y: continuous identity aes=y data=[35.8155, 36.5896] grid=TRUE/TRUE
      model cell-2-axis-y-1 (no meta)
      model cell-2-axis-x-3 (no meta)
      model comp-1-legend (no meta)
      model cell-3-plot-background (no meta)
      model cell-3-panel-1-1 cell=cell-3 cartesian=TRUE
        x: continuous identity aes=x data=[-82.0778, -75.7732] grid=TRUE/TRUE
        y: continuous identity aes=y data=[35.8155, 36.5896] grid=TRUE/TRUE
      model cell-3-axis-y-1 (no meta)
      model cell-3-axis-x-3 (no meta)
      model cell-4-plot-background (no meta)
      model cell-4-panel-1-1 cell=cell-4 cartesian=TRUE
        x: continuous identity aes=x data=[-82.0778, -75.7732] grid=TRUE/TRUE
        y: continuous identity aes=y data=[35.8155, 36.5896] grid=TRUE/TRUE
      model cell-4-axis-y-1 (no meta)
      model cell-4-axis-x-3 (no meta)
      model comp-2-legend (no meta)
      meta cell-1:p1-1:l1: tooltip=24 legend=24 join=24
      meta cell-2:p1-1:l1: tooltip=24 legend=24 join=24
      meta cell-3:p1-1:l1: tooltip=24 legend=24 join=24
      meta cell-4:p1-1:l1: tooltip=24 legend=24 join=24
      meta legend:fill: tooltip=6 legend_for=6
      lint scales: cell-1 fill(3); cell-2 fill(3); cell-3 fill(3); cell-4 fill(3)
      lint legends: comp-1-legend(3) comp-2-legend(3)

# case 13: container=nested facet=wrap legend=inside sec=none coord=flip marginal=none inset=plot xlab=short page=narrow titles=titles interact=none anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=nested facet=wrap legend=inside sec=none coord=flip marginal=none inset=plot xlab=short page=narrow titles=titles interact=none anim=none
      warning: Not enough room for the panels: left out the cell vertical axis titles, cell vertical tick labels (with their ticks), cell horizontal axis title, inset title, inset x-axis title, inset x tick labels (with their ticks), inset y-axis title, and inset y tick labels (with their ticks).
      ! The panels still have almost no room.
      i Make the plot (or its composition cell) larger, or the inset larger, to keep them.
      cell-1-plot
        cell-1-plot-background
        cell-1-panel-area
          cell-1-panel-1-1 {layer-1-point-g1}
          cell-1-panel-1-2 {layer-1-point-g2}
          cell-1-panel-1-3 {layer-1-point-g3}
          cell-1-axis-x-3
          cell-1-axis-x-5
          cell-1-axis-x-7
          cell-1-strip-1-1
          cell-1-strip-1-2
          cell-1-strip-1-3
          cell-1-axis-title-x
          cell-1-legend-inside-anchor
            cell-1-legend
          cell-1-inset-1
            cell-1-inset-1-plot
              cell-1-inset-1-plot-background
              cell-1-inset-1-panel-area
                cell-1-inset-1-panel-1-1 {layer-1-bar-g4}
      cell-2-plot
        cell-2-plot-background
        cell-2-panel-area
          cell-2-panel-1-1 {layer-1-point-g5}
          cell-2-axis-y-1
          cell-2-axis-x-3
          cell-2-axis-title-y
          cell-2-axis-title-x
          cell-2-legend-inside-anchor
            cell-2-legend
      cell-3-panel-1-1 {layer-1-point-g6}
      cell-3-axis-y-4
      cell-3-axis-x-3
      cell-3-axis-title-y
      cell-3-legend-inside-anchor
        cell-3-legend
      cell-4-panel-1-1 {layer-1-point-g7}
      cell-4-axis-y-12
      cell-4-axis-x-3
      cell-4-axis-title-y
      cell-4-axis-title-x
      cell-4-legend-inside-anchor
        cell-4-legend
      pan: cell-1-panel-1-1, cell-1-panel-1-2, cell-1-panel-1-3, cell-1-inset-1-panel-1-1, cell-2-panel-1-1, cell-3-panel-1-1, cell-4-panel-1-1
      text <root>: A title | A subtitle | A caption
      text cell-1-strip-1-1: 3
      text cell-1-strip-1-2: 4
      text cell-1-strip-1-3: 5
      text cell-1-axis-title-x: mpg
      text cell-1-legend: cyl_f | 4 | 6 | 8
      text cell-2-axis-title-y: hp
      text cell-2-axis-title-x: qsec
      text cell-2-legend: cyl_f | 4 | 6 | 8
      text cell-3-axis-title-y: disp
      text cell-3-legend: cyl_f | 4 | 6 | 8
      text cell-4-axis-title-y: qsec
      text cell-4-axis-title-x: hp
      text cell-4-legend: cyl_f | 4 | 6 | 8
      model cell-1-plot-background (no meta)
      model cell-1-panel-1-1 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
        y: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
      model cell-1-panel-1-2 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
        y: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
      model cell-1-panel-1-3 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
        y: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
      model cell-1-axis-x-3 (no meta)
      model cell-1-axis-x-5 (no meta)
      model cell-1-axis-x-7 (no meta)
      model cell-1-strip-1-1 (no meta)
      model cell-1-strip-1-2 (no meta)
      model cell-1-strip-1-3 (no meta)
      model cell-1-legend (no meta)
      model cell-1-inset-1-plot-background (no meta)
      model cell-1-inset-1-panel-1-1 cell=cell-1:inset-1 cartesian=TRUE
        x: continuous identity aes=x data=[8.72143, 35.5786] grid=TRUE/TRUE
        y: continuous identity aes=y data=[0, 8] grid=TRUE/TRUE
      model cell-2-plot-background (no meta)
      model cell-2-panel-1-1 cell=cell-2 cartesian=TRUE
        x: continuous identity aes=y data=[14.5, 22.9] grid=TRUE/TRUE
        y: continuous identity aes=x data=[52, 335] grid=TRUE/TRUE
      model cell-2-axis-y-1 (no meta)
      model cell-2-axis-x-3 (no meta)
      model cell-2-legend (no meta)
      model cell-3-panel-1-1 cell=cell-3 cartesian=TRUE
        x: continuous identity aes=y data=[2.76, 4.93] grid=TRUE/TRUE
        y: continuous identity aes=x data=[71.1, 472] grid=TRUE/TRUE
      model cell-3-axis-y-4 (no meta)
      model cell-3-axis-x-3 (no meta)
      model cell-3-legend (no meta)
      model cell-4-panel-1-1 cell=cell-4 cartesian=TRUE
        x: continuous identity aes=y data=[52, 335] grid=TRUE/TRUE
        y: continuous identity aes=x data=[14.5, 22.9] grid=TRUE/TRUE
      model cell-4-axis-y-12 (no meta)
      model cell-4-axis-x-3 (no meta)
      model cell-4-legend (no meta)
      lint scales: cell-1-inset-1 none; cell-1 color(3); cell-2 color(3); cell-3 color(3); cell-4 color(3)

# case 14: container=nested facet=grid legend=collect sec=both coord=cartesian marginal=none inset=panel xlab=long page=mid titles=tags interact=none anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=nested facet=grid legend=collect sec=both coord=cartesian marginal=none inset=panel xlab=long page=mid titles=tags interact=none anim=none
      warning: Not enough room for the panels: left out the cell legends, cell secondary x axes, cell x-axis titles, cell x tick labels (with their ticks), inset title, inset x-axis title, inset x tick labels (with their ticks), inset y-axis title, and inset y tick labels (with their ticks).
      ! The panels still have almost no room.
      i Make the plot (or its composition cell) taller, or the inset larger, to keep them.
      cell-1-plot
        cell-1-plot-background
        cell-1-panel-area
          cell-1-panel-1-1 {layer-1-point-g1}
          cell-1-panel-1-2 {layer-1-point-g2}
          cell-1-panel-1-3
          cell-1-panel-2-1
          cell-1-panel-2-2 {layer-1-point-g3}
          cell-1-panel-2-3 {layer-1-point-g4}
          cell-1-axis-y-2
          cell-1-axis-y-4
          cell-1-axis-y2-2
          cell-1-axis-y2-4
          cell-1-strip-col-1
          cell-1-strip-col-2
          cell-1-strip-col-3
          cell-1-strip-row-1
          cell-1-strip-row-2
          cell-1-axis-title-y
          cell-1-axis-title-y2
          cell-1-inset-1
            cell-1-inset-1-plot
              cell-1-inset-1-plot-background
              cell-1-inset-1-panel-area
                cell-1-inset-1-panel-1-1 {layer-1-bar-g5}
      cell-2-plot
        cell-2-plot-background
        cell-2-panel-area
          cell-2-panel-1-1 {layer-1-point-g6}
          cell-2-axis-y-1
          cell-2-axis-x-3
          cell-2-axis-y2-1
          cell-2-axis-title-y
          cell-2-axis-title-y2
      cell-3-panel-1-1 {layer-1-point-g7}
      cell-3-axis-y-4
      cell-3-axis-x-3
      cell-3-axis-y2-4
      cell-3-axis-title-y
      cell-3-axis-title-y2
      cell-4-panel-1-1 {layer-1-point-g8}
      cell-4-axis-y-12
      cell-4-axis-x-3
      cell-4-axis-y2-12
      cell-4-axis-title-y
      cell-4-axis-title-y2
      cell-4-legend
      pan: cell-1-panel-1-1, cell-1-panel-1-2, cell-1-panel-1-3, cell-1-panel-2-1, cell-1-panel-2-2, cell-1-panel-2-3, cell-1-inset-1-panel-1-1, cell-2-panel-1-1, cell-3-panel-1-1, cell-4-panel-1-1
      text <root>: A | B
      text cell-1-strip-col-1: 3
      text cell-1-strip-col-2: 4
      text cell-1-strip-col-3: 5
      text cell-1-strip-row-1: 0
      text cell-1-strip-row-2: 1
      text cell-1-axis-title-y: mpg
      text cell-1-axis-title-y2: mpg
      text cell-2-axis-title-y: qsec
      text cell-2-axis-title-y2: qsec
      text cell-3-axis-title-y: drat
      text cell-3-axis-title-y2: drat
      text cell-4-axis-title-y: hp
      text cell-4-axis-title-y2: hp
      text cell-4-legend: cyl_f | 4 | 6 | 8
      model cell-1-plot-background (no meta)
      model cell-1-panel-1-1 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
      model cell-1-panel-1-2 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
      model cell-1-panel-1-3 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
      model cell-1-panel-2-1 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
      model cell-1-panel-2-2 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
      model cell-1-panel-2-3 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
      model cell-1-axis-y-2 (no meta)
      model cell-1-axis-y-4 (no meta)
      model cell-1-axis-y2-2 (no meta)
      model cell-1-axis-y2-4 (no meta)
      model cell-1-strip-col-1 (no meta)
      model cell-1-strip-col-2 (no meta)
      model cell-1-strip-col-3 (no meta)
      model cell-1-strip-row-1 (no meta)
      model cell-1-strip-row-2 (no meta)
      model cell-1-inset-1-plot-background (no meta)
      model cell-1-inset-1-panel-1-1 cell=cell-1:inset-1 cartesian=TRUE
        x: continuous identity aes=x data=[8.72143, 35.5786] grid=TRUE/TRUE
        y: continuous identity aes=y data=[0, 8] grid=TRUE/TRUE
      model cell-2-plot-background (no meta)
      model cell-2-panel-1-1 cell=cell-2 cartesian=TRUE
        x: continuous identity aes=x data=[52, 335] grid=TRUE/TRUE
        y: continuous identity aes=y data=[14.5, 22.9] grid=TRUE/TRUE
      model cell-2-axis-y-1 (no meta)
      model cell-2-axis-x-3 (no meta)
      model cell-2-axis-y2-1 (no meta)
      model cell-3-panel-1-1 cell=cell-3 cartesian=TRUE
        x: continuous identity aes=x data=[71.1, 472] grid=TRUE/TRUE
        y: continuous identity aes=y data=[2.76, 4.93] grid=TRUE/TRUE
      model cell-3-axis-y-4 (no meta)
      model cell-3-axis-x-3 (no meta)
      model cell-3-axis-y2-4 (no meta)
      model cell-4-panel-1-1 cell=cell-4 cartesian=TRUE
        x: continuous identity aes=x data=[14.5, 22.9] grid=TRUE/TRUE
        y: continuous identity aes=y data=[52, 335] grid=TRUE/TRUE
      model cell-4-axis-y-12 (no meta)
      model cell-4-axis-x-3 (no meta)
      model cell-4-axis-y2-12 (no meta)
      model cell-4-legend (no meta)
      lint scales: cell-1-inset-1 none; cell-1 color(3); cell-2 color(3); cell-3 color(3); cell-4 color(3)

# case 16: container=as_mark facet=none legend=none sec=both coord=sf marginal=none inset=none xlab=short page=short titles=titles interact=keys anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=as_mark facet=none legend=none sec=both coord=sf marginal=none inset=none xlab=short page=short titles=titles interact=keys anim=none
      note: secondary axes left out: a map rejects them (VP-259)
      warning: Not enough height for the panels: left out the title.
      i Make the plot (or its composition cell) taller to keep them.
      plot
        plot-background
        panel-area
          panel-1-1 {layer-1-point-g1}
          panel-1-1-overlay
            mark-1-plot
              mark-1-plot-background
              mark-1-panel-area
                mark-1-panel-1-1 {layer-1-sf-g2, layer-1-sf-g3, layer-1-sf-g4, layer-1-sf-g5, layer-1-sf-g6, layer-1-sf-g7, layer-1-sf-g8, layer-1-sf-g9, layer-1-sf-g10, layer-1-sf-g11, layer-1-sf-g12, layer-1-sf-g13, layer-1-sf-g14, layer-1-sf-g15, layer-1-sf-g16, layer-1-sf-g17, layer-1-sf-g18, layer-1-sf-g19, layer-1-sf-g20, layer-1-sf-g21, layer-1-sf-g22, layer-1-sf-g23, layer-1-sf-g24, layer-1-sf-g25}
                mark-1-axis-y-3
                mark-1-axis-x-3
                mark-1-axis-title-y
                mark-1-axis-title-x
          axis-y-1
          axis-x-3
          axis-title-y
          axis-title-x
      pan: panel-1-1, mark-1-panel-1-1
      text mark-1-panel-1-1: 82°W | 81°W | 80°W | 79°W | 78°W | 77°W | 76°W | 35.8°N | 36°N | 36.2°N | 36.4°N | 36.6°N
      text mark-1-axis-title-y: y
      text mark-1-axis-title-x: x
      text mark-1-panel-area: A title | A subtitle | A caption
      text axis-title-y: y
      text axis-title-x: x
      key mark-1 (24)
      model plot-background (no meta)
      model panel-1-1 cartesian=TRUE
        x: continuous identity aes=x data=[0, 10] grid=TRUE/TRUE
        y: continuous identity aes=y data=[0, 10] grid=TRUE/TRUE
      model mark-1-plot-background (no meta)
      model mark-1-panel-1-1 cell=mark-1 cartesian=TRUE
        x: continuous identity aes=x data=[-82.0778, -75.7732] grid=TRUE/TRUE
        y: continuous identity aes=y data=[35.8155, 36.5896] grid=TRUE/TRUE
      model mark-1-axis-y-3 (no meta)
      model mark-1-axis-x-3 (no meta)
      model axis-y-1 (no meta)
      model axis-x-3 (no meta)
      meta mark-1: legend=24 join=24
      lint scales: none

# case 18: container=as_mark facet=grid legend=inside sec=x coord=cartesian marginal=none inset=none xlab=long page=short titles=none interact=none anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=as_mark facet=grid legend=inside sec=x coord=cartesian marginal=none inset=none xlab=long page=short titles=none interact=none anim=none
      warning: Not enough width for the panels: left out the mark plot secondary x tick labels (with their ticks) and mark plot x tick labels (with their ticks).
      i Make the plot drawn as a mark wider (its `width` / `height`) to keep them.
      plot
        plot-background
        panel-area
          panel-1-1 {layer-1-point-g1}
          panel-1-1-overlay
            mark-1-plot
              mark-1-plot-background
              mark-1-panel-area
                mark-1-panel-1-1 {layer-1-point-g2}
                mark-1-panel-1-2 {layer-1-point-g3}
                mark-1-panel-1-3
                mark-1-panel-2-1
                mark-1-panel-2-2 {layer-1-point-g4}
                mark-1-panel-2-3 {layer-1-point-g5}
                mark-1-axis-y-4
                mark-1-axis-y-6
                mark-1-strip-col-1
                mark-1-strip-col-2
                mark-1-strip-col-3
                mark-1-strip-row-1
                mark-1-strip-row-2
                mark-1-axis-title-y
                mark-1-axis-title-x
                mark-1-axis-title-x2
                mark-1-legend-inside-anchor
                  mark-1-legend
          axis-y-1
          axis-x-3
          axis-title-y
          axis-title-x
      pan: panel-1-1, mark-1-panel-1-1, mark-1-panel-1-2, mark-1-panel-1-3, mark-1-panel-2-1, mark-1-panel-2-2, mark-1-panel-2-3
      text mark-1-strip-col-1: 3
      text mark-1-strip-col-2: 4
      text mark-1-strip-col-3: 5
      text mark-1-strip-row-1: 0
      text mark-1-strip-row-2: 1
      text mark-1-axis-title-y: mpg
      text mark-1-axis-title-x: wt
      text mark-1-axis-title-x2: twice
      text mark-1-legend: cyl_f | 4 | 6 | 8
      text axis-title-y: y
      text axis-title-x: x
      model plot-background (no meta)
      model panel-1-1 cartesian=TRUE
        x: continuous identity aes=x data=[0, 10] grid=TRUE/TRUE
        y: continuous identity aes=y data=[0, 10] grid=TRUE/TRUE
      model mark-1-plot-background (no meta)
      model mark-1-panel-1-1 cell=mark-1 cartesian=TRUE
        x: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
      model mark-1-panel-1-2 cell=mark-1 cartesian=TRUE
        x: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
      model mark-1-panel-1-3 cell=mark-1 cartesian=TRUE
        x: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
      model mark-1-panel-2-1 cell=mark-1 cartesian=TRUE
        x: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
      model mark-1-panel-2-2 cell=mark-1 cartesian=TRUE
        x: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
      model mark-1-panel-2-3 cell=mark-1 cartesian=TRUE
        x: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
      model mark-1-axis-y-4 (no meta)
      model mark-1-axis-y-6 (no meta)
      model mark-1-strip-col-1 (no meta)
      model mark-1-strip-col-2 (no meta)
      model mark-1-strip-col-3 (no meta)
      model mark-1-strip-row-1 (no meta)
      model mark-1-strip-row-2 (no meta)
      model mark-1-legend (no meta)
      model axis-y-1 (no meta)
      model axis-x-3 (no meta)
      lint scales: none

# case 19: container=single facet=none legend=inside sec=y coord=fixed marginal=none inset=none xlab=short page=mid titles=titles interact=tooltip anim=states

    Code
      cat(lines, sep = "\n")
    Output
      container=single facet=none legend=inside sec=y coord=fixed marginal=none inset=none xlab=short page=mid titles=titles interact=tooltip anim=states
      warning: Some keyframes will cut rather than tween.
      * "3 -> 4", "4 -> 5", and "5 -> 3": some marks cannot be matched between the states (an unkeyed decoration that comes and goes, or a line or path whose number of points changes and cannot be morphed), so they switch halfway through instead of moving.
      i Marks are matched by their identity (see `animate()`); one that is only in one state fades in or out.
      warning: Not enough height for the panels: left out the caption, subtitle, title, x-axis title, and x tick labels (with their ticks).
      i Make the plot (or its composition cell) taller to keep them.
      -- frame 1
      plot
        plot-background
        panel-area
          panel-1-1 {layer-1-point-g1, layer-2-line-g2, layer-2-line-g3, layer-2-line-g4}
          axis-y-1
          axis-y2-1
          axis-title-y
          axis-title-y2
          legend-inside-anchor
            legend
      pan: panel-1-1
      text axis-title-y: mpg
      text axis-title-y2: mpg
      text legend: cyl_f | 4 | 6 | 8
      key <bare> (26)
      key legend:color (3)
      -- frame 3
      plot
        plot-background
        panel-area
          panel-1-1 {layer-1-point-g1, layer-2-line-g2, layer-2-line-g3, layer-2-line-g4}
          axis-y-1
          axis-y2-1
          axis-title-y
          axis-title-y2
          legend-inside-anchor
            legend
      pan: panel-1-1
      text axis-title-y: mpg
      text axis-title-y2: mpg
      text legend: cyl_f | 4 | 6 | 8
      key <bare> (18)
      key legend:color (3)
      -- keyframe first
      model plot-background (no meta)
      model panel-1-1 cartesian=TRUE
        x: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
      model axis-y-1 (no meta)
      model axis-y2-1 (no meta)
      model legend (no meta)
      meta <bare>: tooltip=15 legend=15
      meta legend:color: tooltip=3 legend_for=3
      -- keyframe last
      model plot-background (no meta)
      model panel-1-1 cartesian=TRUE
        x: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
      model axis-y-1 (no meta)
      model axis-y2-1 (no meta)
      model legend (no meta)
      meta <bare>: tooltip=5 legend=5
      meta legend:color: tooltip=3 legend_for=3
      lint scales: color(3)

# case 20: container=hconcat facet=none legend=none sec=none coord=flip marginal=none inset=none xlab=short page=mid titles=none interact=keys anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=hconcat facet=none legend=none sec=none coord=flip marginal=none inset=none xlab=short page=mid titles=none interact=keys anim=none
      cell-1-panel-1-1 {layer-1-point-g1}
      cell-1-axis-y-4
      cell-1-axis-x-3
      cell-1-axis-title-y
      cell-1-axis-title-x
      cell-2-panel-1-1 {layer-1-point-g2}
      cell-2-axis-y-4
      cell-2-axis-x-8
      cell-2-axis-title-y
      cell-2-axis-title-x
      pan: cell-1-panel-1-1, cell-2-panel-1-1
      text cell-1-axis-title-y: wt
      text cell-1-axis-title-x: mpg
      text cell-2-axis-title-y: hp
      text cell-2-axis-title-x: qsec
      key cell-1 (32)
      key cell-2 (32)
      model cell-1-panel-1-1 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
        y: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
      model cell-1-axis-y-4 (no meta)
      model cell-1-axis-x-3 (no meta)
      model cell-2-panel-1-1 cell=cell-2 cartesian=TRUE
        x: continuous identity aes=y data=[14.5, 22.9] grid=TRUE/TRUE
        y: continuous identity aes=x data=[52, 335] grid=TRUE/TRUE
      model cell-2-axis-y-4 (no meta)
      model cell-2-axis-x-8 (no meta)
      meta cell-1: legend=32 join=32
      meta cell-2: legend=32 join=32
      lint scales: cell-1 color(3); cell-2 color(3)

# case 23: container=hconcat facet=none legend=collect sec=x coord=cartesian marginal=none inset=none xlab=short page=narrow titles=none interact=selection anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=hconcat facet=none legend=collect sec=x coord=cartesian marginal=none inset=none xlab=short page=narrow titles=none interact=selection anim=none
      warning: Not enough width for the panels: left out the cell y-axis titles.
      i Make the plot (or its composition cell) wider to keep them.
      legend
      cell-1-panel-1-1 {layer-1-point-g1}
      cell-1-axis-y-6
      cell-1-axis-x-3
      cell-1-axis-x2-3
      cell-1-axis-title-x
      cell-1-axis-title-x2
      cell-2-panel-1-1 {layer-1-point-g2}
      cell-2-axis-y-6
      cell-2-axis-x-8
      cell-2-axis-x2-8
      cell-2-axis-title-x
      cell-2-axis-title-x2
      pan: cell-1-panel-1-1, cell-2-panel-1-1
      text legend: cyl_f | 4 | 6 | 8
      text cell-1-axis-title-x: wt
      text cell-1-axis-title-x2: twice
      text cell-2-axis-title-x: hp
      text cell-2-axis-title-x2: twice
      key cell-1:p1-1:l1 (32)
      key cell-2:p1-1:l1 (32)
      key legend:color (3)
      model legend (no meta)
      model cell-1-panel-1-1 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
      model cell-1-axis-y-6 (no meta)
      model cell-1-axis-x-3 (no meta)
      model cell-1-axis-x2-3 (no meta)
      model cell-2-panel-1-1 cell=cell-2 cartesian=TRUE
        x: continuous identity aes=x data=[52, 335] grid=TRUE/TRUE
        y: continuous identity aes=y data=[14.5, 22.9] grid=TRUE/TRUE
      model cell-2-axis-y-6 (no meta)
      model cell-2-axis-x-8 (no meta)
      model cell-2-axis-x2-8 (no meta)
      meta cell-1:p1-1:l1: legend=32 cond=32 join=32
      meta cell-2:p1-1:l1: legend=32 cond=32 join=32
      meta legend:color: legend_for=3 tooltip=3
      cond: cell-1:pick:color, cell-2:pick:color
      lint scales: cell-1 color(3); cell-2 color(3)
      lint legends: legend(3)

# case 24: container=vconcat facet=none legend=none sec=none coord=flip marginal=none inset=none xlab=long page=narrow titles=tags interact=keys anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=vconcat facet=none legend=none sec=none coord=flip marginal=none inset=none xlab=long page=narrow titles=tags interact=keys anim=none
      warning: Not enough height for the panels: left out the cell horizontal axis titles.
      i Make the plot (or its composition cell) taller to keep them.
      cell-1-panel-1-1 {layer-1-point-g1}
      cell-1-axis-y-5
      cell-1-axis-x-3
      cell-1-axis-title-y
      cell-2-panel-1-1 {layer-1-point-g2}
      cell-2-axis-y-14
      cell-2-axis-x-3
      cell-2-axis-title-y
      pan: cell-1-panel-1-1, cell-2-panel-1-1
      text cell-1-axis-title-y: wt
      text cell-2-axis-title-y: hp
      text <root>: A | B
      key cell-1 (32)
      key cell-2 (32)
      model cell-1-panel-1-1 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
        y: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
      model cell-1-axis-y-5 (no meta)
      model cell-1-axis-x-3 (no meta)
      model cell-2-panel-1-1 cell=cell-2 cartesian=TRUE
        x: continuous identity aes=y data=[14.5, 22.9] grid=TRUE/TRUE
        y: continuous identity aes=x data=[52, 335] grid=TRUE/TRUE
      model cell-2-axis-y-14 (no meta)
      model cell-2-axis-x-3 (no meta)
      meta cell-1: legend=32 join=32
      meta cell-2: legend=32 join=32
      lint scales: cell-1 color(3); cell-2 color(3)

# case 26: container=vconcat facet=none legend=inside sec=y coord=cartesian marginal=none inset=none xlab=short page=short titles=tags interact=none anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=vconcat facet=none legend=inside sec=y coord=cartesian marginal=none inset=none xlab=short page=short titles=tags interact=none anim=none
      warning: Not enough height for the panels: left out the cell x-axis titles and cell x tick labels (with their ticks).
      ! The panels still have almost no room.
      i Make the plot (or its composition cell) taller to keep them.
      cell-1-panel-1-1 {layer-1-point-g1}
      cell-1-axis-y-5
      cell-1-axis-y2-5
      cell-1-axis-title-y
      cell-1-axis-title-y2
      cell-1-legend-inside-anchor
        cell-1-legend
      cell-2-panel-1-1 {layer-1-point-g2}
      cell-2-axis-y-14
      cell-2-axis-y2-14
      cell-2-axis-title-y
      cell-2-axis-title-y2
      cell-2-legend-inside-anchor
        cell-2-legend
      pan: cell-1-panel-1-1, cell-2-panel-1-1
      text cell-1-axis-title-y: mpg
      text cell-1-axis-title-y2: mpg
      text cell-1-legend: cyl_f | 4 | 6 | 8
      text cell-2-axis-title-y: qsec
      text cell-2-axis-title-y2: qsec
      text cell-2-legend: cyl_f | 4 | 6 | 8
      text <root>: A | B
      model cell-1-panel-1-1 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
      model cell-1-axis-y-5 (no meta)
      model cell-1-axis-y2-5 (no meta)
      model cell-1-legend (no meta)
      model cell-2-panel-1-1 cell=cell-2 cartesian=TRUE
        x: continuous identity aes=x data=[52, 335] grid=TRUE/TRUE
        y: continuous identity aes=y data=[14.5, 22.9] grid=TRUE/TRUE
      model cell-2-axis-y-14 (no meta)
      model cell-2-axis-y2-14 (no meta)
      model cell-2-legend (no meta)
      lint scales: cell-1 color(3); cell-2 color(3)

# case 28: container=fallback facet=none legend=bottom sec=x coord=cartesian marginal=none inset=panel xlab=short page=narrow titles=tags interact=tooltip anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=fallback facet=none legend=bottom sec=x coord=cartesian marginal=none inset=panel xlab=short page=narrow titles=tags interact=tooltip anim=none
      warning: Not enough room for the panels: left out the cell legends, cell y-axis titles, inset title, inset y-axis title, inset y tick labels (with their ticks), inset x-axis title, and inset x tick labels (with their ticks).
      ! The panels still have almost no room.
      i Make the plot (or its composition cell) wider, or the inset larger, to keep them.
      cell-1-plot
        cell-1-plot-background
        cell-1-panel-area
          cell-1-panel-1-1 {layer-1-point-g1}
          cell-1-axis-y-3
          cell-1-axis-x-3
          cell-1-axis-x2-3
          cell-1-axis-title-y
          cell-1-axis-title-x
          cell-1-axis-title-x2
          cell-1-inset-1
            cell-1-inset-1-plot
              cell-1-inset-1-plot-background
              cell-1-inset-1-panel-area
                cell-1-inset-1-panel-1-1 {layer-1-bar-g2}
      cell-2-plot
        cell-2-plot-background
        cell-2-panel-area
          cell-2-panel-1-1 {layer-1-point-g3}
          cell-2-panel-1-2 {layer-1-point-g4}
          cell-2-panel-2-1 {layer-1-point-g5}
          cell-2-axis-y-4
          cell-2-axis-y-7
          cell-2-axis-x-3
          cell-2-axis-x-5
          cell-2-axis-x2-3
          cell-2-axis-x2-5
          cell-2-strip-1-1
          cell-2-strip-1-2
          cell-2-strip-2-1
          cell-2-axis-title-x
          cell-2-axis-title-x2
      pan: cell-1-panel-1-1, cell-1-inset-1-panel-1-1, cell-2-panel-1-1, cell-2-panel-1-2, cell-2-panel-2-1
      text <root>: A | B
      text cell-1-axis-title-y: mpg
      text cell-1-axis-title-x: wt
      text cell-1-axis-title-x2: twice
      text cell-2-strip-1-1: 3
      text cell-2-strip-1-2: 4
      text cell-2-strip-2-1: 5
      text cell-2-axis-title-x: hp
      text cell-2-axis-title-x2: twice
      key cell-1:p1-1:l1 (32)
      key cell-2:p1-1:l1 (15)
      key cell-2:p1-2:l1 (12)
      key cell-2:p2-1:l1 (5)
      model cell-1-plot-background (no meta)
      model cell-1-panel-1-1 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
      model cell-1-axis-y-3 (no meta)
      model cell-1-axis-x-3 (no meta)
      model cell-1-axis-x2-3 (no meta)
      model cell-1-inset-1-plot-background (no meta)
      model cell-1-inset-1-panel-1-1 cell=cell-1:inset-1 cartesian=TRUE
        x: continuous identity aes=x data=[8.72143, 35.5786] grid=TRUE/TRUE
        y: continuous identity aes=y data=[0, 8] grid=TRUE/TRUE
      model cell-2-plot-background (no meta)
      model cell-2-panel-1-1 cell=cell-2 cartesian=TRUE
        x: continuous identity aes=x data=[52, 335] grid=TRUE/TRUE
        y: continuous identity aes=y data=[14.5, 22.9] grid=TRUE/TRUE
      model cell-2-panel-1-2 cell=cell-2 cartesian=TRUE
        x: continuous identity aes=x data=[52, 335] grid=TRUE/TRUE
        y: continuous identity aes=y data=[14.5, 22.9] grid=TRUE/TRUE
      model cell-2-panel-2-1 cell=cell-2 cartesian=TRUE
        x: continuous identity aes=x data=[52, 335] grid=TRUE/TRUE
        y: continuous identity aes=y data=[14.5, 22.9] grid=TRUE/TRUE
      model cell-2-axis-y-4 (no meta)
      model cell-2-axis-y-7 (no meta)
      model cell-2-axis-x-3 (no meta)
      model cell-2-axis-x-5 (no meta)
      model cell-2-axis-x2-3 (no meta)
      model cell-2-axis-x2-5 (no meta)
      model cell-2-strip-1-1 (no meta)
      model cell-2-strip-1-2 (no meta)
      model cell-2-strip-2-1 (no meta)
      meta cell-1:p1-1:l1: tooltip=32 legend=32 join=32
      meta cell-2:p1-1:l1: tooltip=15 legend=15 join=15
      meta cell-2:p1-2:l1: tooltip=12 legend=12 join=12
      meta cell-2:p2-1:l1: tooltip=5 legend=5 join=5
      lint scales: cell-1-inset-1 none; cell-1 color(3); cell-2 color(3)

# case 29: container=fallback facet=wrap legend=collect sec=none coord=fixed marginal=none inset=plot xlab=short page=mid titles=tags interact=none anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=fallback facet=wrap legend=collect sec=none coord=fixed marginal=none inset=plot xlab=short page=mid titles=tags interact=none anim=none
      warning: Not enough room for the panels: left out the cell x-axis titles, cell x tick labels (with their ticks), cell y-axis titles, cell y tick labels (with their ticks), inset title, inset x-axis title, inset x tick labels (with their ticks), inset y-axis title, and inset y tick labels (with their ticks).
      ! The panels still have almost no room.
      i Make the plot (or its composition cell) larger, or the inset larger, to keep them.
      cell-1-plot
        cell-1-plot-background
        cell-1-panel-area
          cell-1-panel-1-1 {layer-1-point-g1}
          cell-1-panel-1-2 {layer-1-point-g2}
          cell-1-panel-1-3 {layer-1-point-g3}
          cell-1-axis-y-2
          cell-1-strip-1-1
          cell-1-strip-1-2
          cell-1-strip-1-3
          cell-1-axis-title-y
          cell-1-inset-1
            cell-1-inset-1-plot
              cell-1-inset-1-plot-background
              cell-1-inset-1-panel-area
                cell-1-inset-1-panel-1-1 {layer-1-bar-g4}
      cell-2-plot
        cell-2-plot-background
        cell-2-panel-area
          cell-2-panel-1-1 {layer-1-point-g5}
          cell-2-panel-1-2 {layer-1-point-g6}
          cell-2-panel-2-1 {layer-1-point-g7}
          cell-2-strip-1-1
          cell-2-strip-1-2
          cell-2-strip-2-1
      legend
      pan: cell-1-panel-1-1, cell-1-panel-1-2, cell-1-panel-1-3, cell-1-inset-1-panel-1-1, cell-2-panel-1-1, cell-2-panel-1-2, cell-2-panel-2-1
      text <root>: A | B
      text cell-1-strip-1-1: 3
      text cell-1-strip-1-2: 4
      text cell-1-strip-1-3: 5
      text cell-1-axis-title-y: mpg
      text cell-2-strip-1-1: 3
      text cell-2-strip-1-2: 4
      text cell-2-strip-2-1: 5
      text legend: cyl_f | 4 | 6 | 8
      model cell-1-plot-background (no meta)
      model cell-1-panel-1-1 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
      model cell-1-panel-1-2 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
      model cell-1-panel-1-3 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
      model cell-1-axis-y-2 (no meta)
      model cell-1-strip-1-1 (no meta)
      model cell-1-strip-1-2 (no meta)
      model cell-1-strip-1-3 (no meta)
      model cell-1-inset-1-plot-background (no meta)
      model cell-1-inset-1-panel-1-1 cell=cell-1:inset-1 cartesian=TRUE
        x: continuous identity aes=x data=[8.72143, 35.5786] grid=TRUE/TRUE
        y: continuous identity aes=y data=[0, 8] grid=TRUE/TRUE
      model cell-2-plot-background (no meta)
      model cell-2-panel-1-1 cell=cell-2 cartesian=TRUE
        x: continuous identity aes=x data=[52, 335] grid=TRUE/TRUE
        y: continuous identity aes=y data=[14.5, 22.9] grid=TRUE/TRUE
      model cell-2-panel-1-2 cell=cell-2 cartesian=TRUE
        x: continuous identity aes=x data=[52, 335] grid=TRUE/TRUE
        y: continuous identity aes=y data=[14.5, 22.9] grid=TRUE/TRUE
      model cell-2-panel-2-1 cell=cell-2 cartesian=TRUE
        x: continuous identity aes=x data=[52, 335] grid=TRUE/TRUE
        y: continuous identity aes=y data=[14.5, 22.9] grid=TRUE/TRUE
      model cell-2-strip-1-1 (no meta)
      model cell-2-strip-1-2 (no meta)
      model cell-2-strip-2-1 (no meta)
      model legend (no meta)
      lint scales: cell-1-inset-1 none; cell-1 color(3); cell-2 color(3)
      lint legends: legend(3)

# case 30: container=indep facet=none legend=right sec=y coord=sf marginal=none inset=plot xlab=short page=narrow titles=none interact=none anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=indep facet=none legend=right sec=y coord=sf marginal=none inset=plot xlab=short page=narrow titles=none interact=none anim=none
      note: secondary axes left out: a map rejects them (VP-259)
      warning: Not enough room for the panels: left out the cell y-axis titles, cell y tick labels (with their ticks), cell legends, inset title, inset x-axis title, inset x tick labels (with their ticks), inset y-axis title, and inset y tick labels (with their ticks).
      ! The panels still have almost no room.
      i Make the plot (or its composition cell) wider, or the inset larger, to keep them.
      cell-1-plot
        cell-1-plot-background
        cell-1-panel-area
          cell-1-panel-1-1 {layer-1-sf-g1, layer-1-sf-g2, layer-1-sf-g3}
          cell-1-axis-x-3
          cell-1-axis-title-x
          cell-1-inset-1
            cell-1-inset-1-plot
              cell-1-inset-1-plot-background
              cell-1-inset-1-panel-area
                cell-1-inset-1-panel-1-1 {layer-1-bar-g4}
      cell-2-plot
        cell-2-plot-background
        cell-2-panel-area
          cell-2-panel-1-1 {layer-1-sf-g5, layer-1-sf-g6, layer-1-sf-g7}
          cell-2-axis-x-3
          cell-2-axis-title-x
      pan: cell-1-panel-1-1, cell-1-inset-1-panel-1-1, cell-2-panel-1-1
      text cell-1-panel-1-1: 82°W | 81°W | 80°W | 79°W | 78°W | 77°W | 76°W | 35.8°N | 36°N | 36.2°N | 36.4°N | 36.6°N
      text cell-1-axis-title-x: x
      text cell-2-panel-1-1: 82°W | 81°W | 80°W | 79°W | 78°W | 77°W | 76°W | 35.8°N | 36°N | 36.2°N | 36.4°N | 36.6°N
      text cell-2-axis-title-x: x
      model cell-1-plot-background (no meta)
      model cell-1-panel-1-1 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=x data=[-82.0778, -75.7732] grid=TRUE/TRUE
        y: continuous identity aes=y data=[35.8155, 36.5896] grid=TRUE/TRUE
      model cell-1-axis-x-3 (no meta)
      model cell-1-inset-1-plot-background (no meta)
      model cell-1-inset-1-panel-1-1 cell=cell-1:inset-1 cartesian=TRUE
        x: continuous identity aes=x data=[8.72143, 35.5786] grid=TRUE/TRUE
        y: continuous identity aes=y data=[0, 8] grid=TRUE/TRUE
      model cell-2-plot-background (no meta)
      model cell-2-panel-1-1 cell=cell-2 cartesian=TRUE
        x: continuous identity aes=x data=[-82.0778, -75.7732] grid=TRUE/TRUE
        y: continuous identity aes=y data=[35.8155, 36.5896] grid=TRUE/TRUE
      model cell-2-axis-x-3 (no meta)
      lint scales: cell-1-inset-1 none; cell-1 fill(3); cell-2 fill(3)

# case 31: container=indep facet=none legend=inside sec=none coord=flip marginal=none inset=panel xlab=short page=mid titles=none interact=selection anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=indep facet=none legend=inside sec=none coord=flip marginal=none inset=panel xlab=short page=mid titles=none interact=selection anim=none
      warning: Not enough height for the panels: left out the inset title, inset x-axis title, and inset x tick labels (with their ticks).
      ! The panels still have almost no room.
      i Make the inset taller to keep them.
      cell-1-plot
        cell-1-plot-background
        cell-1-panel-area
          cell-1-panel-1-1 {layer-1-point-g1}
          cell-1-axis-y-1
          cell-1-axis-x-3
          cell-1-axis-title-y
          cell-1-axis-title-x
          cell-1-legend-inside-anchor
            cell-1-legend
          cell-1-inset-1
            cell-1-inset-1-plot
              cell-1-inset-1-plot-background
              cell-1-inset-1-panel-area
                cell-1-inset-1-panel-1-1 {layer-1-bar-g2}
                cell-1-inset-1-axis-y-1
                cell-1-inset-1-axis-title-y
      cell-2-plot
        cell-2-plot-background
        cell-2-panel-area
          cell-2-panel-1-1 {layer-1-point-g3}
          cell-2-axis-y-1
          cell-2-axis-x-3
          cell-2-axis-title-y
          cell-2-axis-title-x
          cell-2-legend-inside-anchor
            cell-2-legend
      pan: cell-1-panel-1-1, cell-1-inset-1-panel-1-1, cell-2-panel-1-1
      text cell-1-axis-title-y: wt
      text cell-1-axis-title-x: mpg
      text cell-1-legend: cyl_f | 4 | 6 | 8
      text cell-1-inset-1-axis-title-y: count
      text cell-2-axis-title-y: hp
      text cell-2-axis-title-x: qsec
      text cell-2-legend: cyl_f | 4 | 6 | 8
      key cell-1:p1-1:l1 (32)
      key cell-2:p1-1:l1 (32)
      key legend:color (6)
      model cell-1-plot-background (no meta)
      model cell-1-panel-1-1 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
        y: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
      model cell-1-axis-y-1 (no meta)
      model cell-1-axis-x-3 (no meta)
      model cell-1-legend (no meta)
      model cell-1-inset-1-plot-background (no meta)
      model cell-1-inset-1-panel-1-1 cell=cell-1:inset-1 cartesian=TRUE
        x: continuous identity aes=x data=[8.72143, 35.5786] grid=TRUE/TRUE
        y: continuous identity aes=y data=[0, 8] grid=TRUE/TRUE
      model cell-1-inset-1-axis-y-1 (no meta)
      model cell-2-plot-background (no meta)
      model cell-2-panel-1-1 cell=cell-2 cartesian=TRUE
        x: continuous identity aes=y data=[14.5, 22.9] grid=TRUE/TRUE
        y: continuous identity aes=x data=[52, 335] grid=TRUE/TRUE
      model cell-2-axis-y-1 (no meta)
      model cell-2-axis-x-3 (no meta)
      model cell-2-legend (no meta)
      meta cell-1:p1-1:l1: legend=32 cond=32 join=32
      meta cell-2:p1-1:l1: legend=32 cond=32 join=32
      meta legend:color: legend_for=6 tooltip=6
      cond: cell-1:pick:color, cell-2:pick:color
      lint scales: cell-1-inset-1 none; cell-1 color(3); cell-2 color(3)

# case 32: container=nested facet=none legend=none sec=x coord=fixed marginal=none inset=none xlab=short page=short titles=none interact=selection anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=nested facet=none legend=none sec=x coord=fixed marginal=none inset=none xlab=short page=short titles=none interact=selection anim=none
      warning: Not enough room for the panels: left out the cell secondary x axes, cell x-axis titles, cell x tick labels (with their ticks), cell y-axis titles, and cell y tick labels (with their ticks).
      ! The panels still have almost no room.
      i Make the plot (or its composition cell) larger to keep them.
      cell-1-plot
        cell-1-plot-background
        cell-1-panel-area
          cell-1-panel-1-1 {layer-1-point-g1}
          cell-1-axis-y-1
          cell-1-axis-title-y
      cell-2-plot
        cell-2-plot-background
        cell-2-panel-area
          cell-2-panel-1-1 {layer-1-point-g2}
      cell-3-plot
        cell-3-plot-background
        cell-3-panel-area
          cell-3-panel-1-1 {layer-1-point-g3}
      cell-4-plot
        cell-4-plot-background
        cell-4-panel-area
          cell-4-panel-1-1 {layer-1-point-g4}
          cell-4-axis-y-1
          cell-4-axis-title-y
      pan: cell-1-panel-1-1, cell-2-panel-1-1, cell-3-panel-1-1, cell-4-panel-1-1
      text cell-1-axis-title-y: mpg
      text cell-4-axis-title-y: hp
      key cell-1:p1-1:l1 (32)
      key cell-2:p1-1:l1 (32)
      key cell-3:p1-1:l1 (32)
      key cell-4:p1-1:l1 (32)
      model cell-1-plot-background (no meta)
      model cell-1-panel-1-1 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
      model cell-1-axis-y-1 (no meta)
      model cell-2-plot-background (no meta)
      model cell-2-panel-1-1 cell=cell-2 cartesian=TRUE
        x: continuous identity aes=x data=[52, 335] grid=TRUE/TRUE
        y: continuous identity aes=y data=[14.5, 22.9] grid=TRUE/TRUE
      model cell-3-plot-background (no meta)
      model cell-3-panel-1-1 cell=cell-3 cartesian=TRUE
        x: continuous identity aes=x data=[71.1, 472] grid=TRUE/TRUE
        y: continuous identity aes=y data=[2.76, 4.93] grid=TRUE/TRUE
      model cell-4-plot-background (no meta)
      model cell-4-panel-1-1 cell=cell-4 cartesian=TRUE
        x: continuous identity aes=x data=[14.5, 22.9] grid=TRUE/TRUE
        y: continuous identity aes=y data=[52, 335] grid=TRUE/TRUE
      model cell-4-axis-y-1 (no meta)
      meta cell-1:p1-1:l1: legend=32 cond=32 join=32
      meta cell-2:p1-1:l1: legend=32 cond=32 join=32
      meta cell-3:p1-1:l1: legend=32 cond=32 join=32
      meta cell-4:p1-1:l1: legend=32 cond=32 join=32
      cond: cell-1:pick:color, cell-2:pick:color, cell-3:pick:color, cell-4:pick:color
      lint scales: cell-1 color(3); cell-2 color(3); cell-3 color(3); cell-4 color(3)

# case 34: container=nested facet=none legend=bottom sec=none coord=polar marginal=none inset=plot xlab=short page=mid titles=titles interact=none anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=nested facet=none legend=bottom sec=none coord=polar marginal=none inset=plot xlab=short page=mid titles=titles interact=none anim=none
      warning: Not enough room for the panels: left out the figure caption, figure subtitle, figure title, cell legends, cell angle and radius labels, inset title, inset x-axis title, inset x tick labels (with their ticks), inset y-axis title, and inset y tick labels (with their ticks).
      ! The panels still have almost no room.
      i Make the plot (or its composition cell) larger, or the inset larger, to keep them.
      cell-1-plot
        cell-1-plot-background
        cell-1-panel-area
          cell-1-panel-1-1 {layer-1-point-g1}
          cell-1-inset-1
            cell-1-inset-1-plot
              cell-1-inset-1-plot-background
              cell-1-inset-1-panel-area
                cell-1-inset-1-panel-1-1 {layer-1-bar-g2}
      cell-2-plot
        cell-2-plot-background
        cell-2-panel-area
          cell-2-panel-1-1 {layer-1-point-g3}
      cell-3-plot
        cell-3-plot-background
        cell-3-panel-area
          cell-3-panel-1-1 {layer-1-point-g4}
      cell-4-plot
        cell-4-plot-background
        cell-4-panel-area
          cell-4-panel-1-1 {layer-1-point-g5}
      pan: cell-1-inset-1-panel-1-1
      text cell-1-panel-1-1: 2 | 3 | 4 | 5 | 15 | 30
      text cell-3-panel-1-1: 100 | 200 | 300 | 400 | 3.0 | 4.5
      model cell-1-plot-background (no meta)
      model cell-1-panel-1-1 (no meta)
      model cell-1-inset-1-plot-background (no meta)
      model cell-1-inset-1-panel-1-1 cell=cell-1:inset-1 cartesian=TRUE
        x: continuous identity aes=x data=[8.72143, 35.5786] grid=TRUE/TRUE
        y: continuous identity aes=y data=[0, 8] grid=TRUE/TRUE
      model cell-2-plot-background (no meta)
      model cell-2-panel-1-1 (no meta)
      model cell-3-plot-background (no meta)
      model cell-3-panel-1-1 (no meta)
      model cell-4-plot-background (no meta)
      model cell-4-panel-1-1 (no meta)
      lint scales: cell-1-inset-1 none; cell-1 color(3); cell-2 color(3); cell-3 color(3); cell-4 color(3)

# case 35: container=as_mark facet=none legend=bottom sec=y coord=fixed marginal=none inset=none xlab=short page=mid titles=tags interact=tooltip anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=as_mark facet=none legend=bottom sec=y coord=fixed marginal=none inset=none xlab=short page=mid titles=tags interact=tooltip anim=none
      warning: Not enough height for the panels: left out the mark plot x-axis title.
      i Make the plot drawn as a mark taller (its `width` / `height`) to keep them.
      plot
        plot-background
        panel-area
          panel-1-1 {layer-1-point-g1}
          panel-1-1-overlay
            mark-1-plot
              mark-1-plot-background
              mark-1-panel-area
                mark-1-panel-1-1 {layer-1-point-g2}
                mark-1-axis-y-2
                mark-1-axis-x-3
                mark-1-axis-y2-2
                mark-1-axis-title-y
                mark-1-axis-title-y2
                mark-1-legend
          axis-y-1
          axis-x-3
          axis-title-y
          axis-title-x
      pan: panel-1-1, mark-1-panel-1-1
      text mark-1-axis-title-y: mpg
      text mark-1-axis-title-y2: mpg
      text mark-1-legend: cyl_f | 4 | 6 | 8
      text mark-1-panel-area: A
      text axis-title-y: y
      text axis-title-x: x
      key legend:color (3)
      key mark-1:p1-1:l1 (32)
      model plot-background (no meta)
      model panel-1-1 cartesian=TRUE
        x: continuous identity aes=x data=[0, 10] grid=TRUE/TRUE
        y: continuous identity aes=y data=[0, 10] grid=TRUE/TRUE
      model mark-1-plot-background (no meta)
      model mark-1-panel-1-1 cell=mark-1 cartesian=TRUE
        x: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
      model mark-1-axis-y-2 (no meta)
      model mark-1-axis-x-3 (no meta)
      model mark-1-axis-y2-2 (no meta)
      model mark-1-legend (no meta)
      model axis-y-1 (no meta)
      model axis-x-3 (no meta)
      meta legend:color: tooltip=3 legend_for=3
      meta mark-1:p1-1:l1: tooltip=32 legend=32 join=32
      lint scales: none

# case 36: container=single facet=none legend=none sec=both coord=cartesian marginal=none inset=none xlab=short page=narrow titles=none interact=selection anim=states

    Code
      cat(lines, sep = "\n")
    Output
      container=single facet=none legend=none sec=both coord=cartesian marginal=none inset=none xlab=short page=narrow titles=none interact=selection anim=states
      warning: Some keyframes will cut rather than tween.
      * "3 -> 4", "4 -> 5", and "5 -> 3": some marks cannot be matched between the states (an unkeyed decoration that comes and goes, or a line or path whose number of points changes and cannot be morphed), so they switch halfway through instead of moving.
      i Marks are matched by their identity (see `animate()`); one that is only in one state fades in or out.
      -- frame 1
      plot
        plot-background
        panel-area
          panel-1-1 {layer-1-point-g1, layer-2-line-g2, layer-2-line-g3, layer-2-line-g4}
          axis-y-3
          axis-x-3
          axis-y2-3
          axis-x2-3
          axis-title-y
          axis-title-x
          axis-title-y2
          axis-title-x2
      pan: panel-1-1
      text axis-title-y: mpg
      text axis-title-x: wt
      text axis-title-y2: mpg
      text axis-title-x2: twice
      key <bare> (26)
      -- frame 3
      plot
        plot-background
        panel-area
          panel-1-1 {layer-1-point-g1, layer-2-line-g2, layer-2-line-g3, layer-2-line-g4}
          axis-y-3
          axis-x-3
          axis-y2-3
          axis-x2-3
          axis-title-y
          axis-title-x
          axis-title-y2
          axis-title-x2
      pan: panel-1-1
      text axis-title-y: mpg
      text axis-title-x: wt
      text axis-title-y2: mpg
      text axis-title-x2: twice
      key <bare> (18)
      -- keyframe first
      model plot-background (no meta)
      model panel-1-1 cartesian=TRUE
        x: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
      model axis-y-3 (no meta)
      model axis-x-3 (no meta)
      model axis-y2-3 (no meta)
      model axis-x2-3 (no meta)
      meta <bare>: legend=18 cond=15
      cond: pick:color
      -- keyframe last
      model plot-background (no meta)
      model panel-1-1 cartesian=TRUE
        x: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
      model axis-y-3 (no meta)
      model axis-x-3 (no meta)
      model axis-y2-3 (no meta)
      model axis-x2-3 (no meta)
      meta <bare>: legend=8 cond=5
      cond: pick:color
      lint scales: color(3)

# case 37: container=hconcat facet=none legend=none sec=both coord=cartesian marginal=none inset=none xlab=short page=short titles=none interact=none anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=hconcat facet=none legend=none sec=both coord=cartesian marginal=none inset=none xlab=short page=short titles=none interact=none anim=none
      warning: Not enough height for the panels: left out the cell secondary x axes.
      i Make the plot (or its composition cell) taller to keep them.
      cell-1-panel-1-1 {layer-1-point-g1}
      cell-1-axis-y-4
      cell-1-axis-x-3
      cell-1-axis-y2-4
      cell-1-axis-title-y
      cell-1-axis-title-x
      cell-1-axis-title-y2
      cell-2-panel-1-1 {layer-1-point-g2}
      cell-2-axis-y-4
      cell-2-axis-x-10
      cell-2-axis-y2-4
      cell-2-axis-title-y
      cell-2-axis-title-x
      cell-2-axis-title-y2
      pan: cell-1-panel-1-1, cell-2-panel-1-1
      text cell-1-axis-title-y: mpg
      text cell-1-axis-title-x: wt
      text cell-1-axis-title-y2: mpg
      text cell-2-axis-title-y: qsec
      text cell-2-axis-title-x: hp
      text cell-2-axis-title-y2: qsec
      model cell-1-panel-1-1 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
      model cell-1-axis-y-4 (no meta)
      model cell-1-axis-x-3 (no meta)
      model cell-1-axis-y2-4 (no meta)
      model cell-2-panel-1-1 cell=cell-2 cartesian=TRUE
        x: continuous identity aes=x data=[52, 335] grid=TRUE/TRUE
        y: continuous identity aes=y data=[14.5, 22.9] grid=TRUE/TRUE
      model cell-2-axis-y-4 (no meta)
      model cell-2-axis-x-10 (no meta)
      model cell-2-axis-y2-4 (no meta)
      lint scales: cell-1 color(3); cell-2 color(3)

# case 39: container=single facet=grid legend=none sec=none coord=polar marginal=none inset=none xlab=short page=narrow titles=none interact=keys anim=states

    Code
      cat(lines, sep = "\n")
    Output
      container=single facet=grid legend=none sec=none coord=polar marginal=none inset=none xlab=short page=narrow titles=none interact=keys anim=states
      -- frame 1
      plot
        plot-background
        panel-area
          panel-1-1 {layer-1-point-g1, layer-2-line-g2, layer-2-line-g3, layer-2-line-g4}
          panel-1-2 {layer-1-point-g1, layer-2-line-g2, layer-2-line-g3}
          panel-1-3
          panel-2-1
          panel-2-2 {layer-1-point-g4, layer-2-line-g5, layer-2-line-g6}
          panel-2-3
          strip-col-1
          strip-col-2
          strip-col-3
          strip-row-1
          strip-row-2
      text panel-1-1: 2 | 3 | 4 | 5 | 15
      text panel-1-2: 2 | 3 | 4 | 5 | 15
      text panel-1-3: 2 | 3 | 4 | 5 | 15
      text panel-2-1: 2 | 3 | 4 | 5 | 15
      text panel-2-2: 2 | 3 | 4 | 5 | 15
      text panel-2-3: 2 | 3 | 4 | 5 | 15
      text strip-col-1: 3
      text strip-col-2: 4
      text strip-col-3: 5
      text strip-row-1: 0
      text strip-row-2: 1
      key <bare> (33)
      -- frame 3
      plot
        plot-background
        panel-area
          panel-1-1 {layer-1-point-g1, layer-2-line-g2, layer-2-line-g3, layer-2-line-g4}
          panel-1-2
          panel-1-3
          panel-2-1
          panel-2-2
          panel-2-3 {layer-1-point-g1, layer-2-line-g2, layer-2-line-g3, layer-2-line-g4}
          strip-col-1
          strip-col-2
          strip-col-3
          strip-row-1
          strip-row-2
      text panel-1-1: 2 | 3 | 4 | 5 | 15
      text panel-1-2: 2 | 3 | 4 | 5 | 15
      text panel-1-3: 2 | 3 | 4 | 5 | 15
      text panel-2-1: 2 | 3 | 4 | 5 | 15
      text panel-2-2: 2 | 3 | 4 | 5 | 15
      text panel-2-3: 2 | 3 | 4 | 5 | 15
      text strip-col-1: 3
      text strip-col-2: 4
      text strip-col-3: 5
      text strip-row-1: 0
      text strip-row-2: 1
      key <bare> (24)
      -- keyframe first
      model plot-background (no meta)
      model panel-1-1 (no meta)
      model panel-1-2 (no meta)
      model panel-1-3 (no meta)
      model panel-2-1 (no meta)
      model panel-2-2 (no meta)
      model panel-2-3 (no meta)
      model strip-col-1 (no meta)
      model strip-col-2 (no meta)
      model strip-col-3 (no meta)
      model strip-row-1 (no meta)
      model strip-row-2 (no meta)
      meta <bare>: legend=15
      -- keyframe last
      model plot-background (no meta)
      model panel-1-1 (no meta)
      model panel-1-2 (no meta)
      model panel-1-3 (no meta)
      model panel-2-1 (no meta)
      model panel-2-2 (no meta)
      model panel-2-3 (no meta)
      model strip-col-1 (no meta)
      model strip-col-2 (no meta)
      model strip-col-3 (no meta)
      model strip-row-1 (no meta)
      model strip-row-2 (no meta)
      meta <bare>: legend=5
      lint scales: color(3)

# case 40: container=fallback facet=none legend=inside sec=none coord=polar marginal=none inset=none xlab=short page=normal titles=none interact=none anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=fallback facet=none legend=inside sec=none coord=polar marginal=none inset=none xlab=short page=normal titles=none interact=none anim=none
      cell-1-plot
        cell-1-plot-background
        cell-1-panel-area
          cell-1-panel-1-1 {layer-1-point-g1}
          cell-1-legend-inside-anchor
            cell-1-legend
      cell-2-plot
        cell-2-plot-background
        cell-2-panel-area
          cell-2-panel-1-1 {layer-1-point-g2}
          cell-2-panel-1-2 {layer-1-point-g3}
          cell-2-panel-2-1 {layer-1-point-g4}
          cell-2-strip-1-1
          cell-2-strip-1-2
          cell-2-strip-2-1
          cell-2-legend-inside-anchor
            cell-2-legend
      text cell-1-panel-1-1: 2 | 3 | 4 | 5 | 15 | 20 | 25 | 30
      text cell-1-legend: cyl_f | 4 | 6 | 8
      text cell-2-panel-1-1: 100 | 150 | 200 | 250 | 300 | 15.0 | 17.5 | 20.0 | 22.5
      text cell-2-panel-1-2: 100 | 150 | 200 | 250 | 300 | 15.0 | 17.5 | 20.0 | 22.5
      text cell-2-panel-2-1: 100 | 150 | 200 | 250 | 300 | 15.0 | 17.5 | 20.0 | 22.5
      text cell-2-strip-1-1: 3
      text cell-2-strip-1-2: 4
      text cell-2-strip-2-1: 5
      text cell-2-legend: cyl_f | 4 | 6 | 8
      model cell-1-plot-background (no meta)
      model cell-1-panel-1-1 (no meta)
      model cell-1-legend (no meta)
      model cell-2-plot-background (no meta)
      model cell-2-panel-1-1 (no meta)
      model cell-2-panel-1-2 (no meta)
      model cell-2-panel-2-1 (no meta)
      model cell-2-strip-1-1 (no meta)
      model cell-2-strip-1-2 (no meta)
      model cell-2-strip-2-1 (no meta)
      model cell-2-legend (no meta)
      lint scales: cell-1 color(3); cell-2 color(3)

# case 41: container=as_mark facet=none legend=none sec=none coord=flip marginal=none inset=none xlab=short page=narrow titles=none interact=none anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=as_mark facet=none legend=none sec=none coord=flip marginal=none inset=none xlab=short page=narrow titles=none interact=none anim=none
      plot
        plot-background
        panel-area
          panel-1-1 {layer-1-point-g1}
          panel-1-1-overlay
            mark-1-plot
              mark-1-plot-background
              mark-1-panel-area
                mark-1-panel-1-1 {layer-1-point-g2}
                mark-1-axis-y-1
                mark-1-axis-x-3
                mark-1-axis-title-y
                mark-1-axis-title-x
          axis-y-1
          axis-x-3
          axis-title-y
          axis-title-x
      pan: panel-1-1, mark-1-panel-1-1
      text mark-1-axis-title-y: wt
      text mark-1-axis-title-x: mpg
      text axis-title-y: y
      text axis-title-x: x
      model plot-background (no meta)
      model panel-1-1 cartesian=TRUE
        x: continuous identity aes=x data=[0, 10] grid=TRUE/TRUE
        y: continuous identity aes=y data=[0, 10] grid=TRUE/TRUE
      model mark-1-plot-background (no meta)
      model mark-1-panel-1-1 cell=mark-1 cartesian=TRUE
        x: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
        y: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
      model mark-1-axis-y-1 (no meta)
      model mark-1-axis-x-3 (no meta)
      model axis-y-1 (no meta)
      model axis-x-3 (no meta)
      lint scales: none

# case 43: container=hconcat facet=none legend=right sec=none coord=cartesian marginal=density inset=none xlab=long page=mid titles=titles interact=keys anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=hconcat facet=none legend=right sec=none coord=cartesian marginal=density inset=none xlab=long page=mid titles=titles interact=keys anim=none
      warning: Not enough height for the panels: left out the figure caption.
      i Make the plot (or its composition cell) taller to keep them.
      cell-1-panel-1-1 {layer-1-point-g1}
      cell-1-marginal-top
      cell-1-marginal-right
      cell-1-axis-y-8
      cell-1-axis-x-3
      cell-1-axis-title-y
      cell-1-axis-title-x
      cell-1-legend
      cell-2-panel-1-1 {layer-1-point-g2}
      cell-2-axis-y-8
      cell-2-axis-x-10
      cell-2-axis-title-y
      cell-2-axis-title-x
      cell-2-legend
      pan: cell-1-panel-1-1, cell-2-panel-1-1
      text <root>: A title | A subtitle
      text cell-1-axis-title-y: mpg
      text cell-1-axis-title-x: wt
      text cell-1-legend: cyl_f | 4 | 6 | 8
      text cell-2-axis-title-y: qsec
      text cell-2-axis-title-x: hp
      text cell-2-legend: cyl_f | 4 | 6 | 8
      key cell-1 (32)
      key cell-2 (32)
      key legend:color (6)
      model cell-1-panel-1-1 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
      model cell-1-axis-y-8 (no meta)
      model cell-1-axis-x-3 (no meta)
      model cell-1-legend (no meta)
      model cell-2-panel-1-1 cell=cell-2 cartesian=TRUE
        x: continuous identity aes=x data=[52, 335] grid=TRUE/TRUE
        y: continuous identity aes=y data=[14.5, 22.9] grid=TRUE/TRUE
      model cell-2-axis-y-8 (no meta)
      model cell-2-axis-x-10 (no meta)
      model cell-2-legend (no meta)
      meta cell-1: legend=32 join=32
      meta cell-2: legend=32 join=32
      meta legend:color: legend_for=6 tooltip=6
      lint scales: cell-1 color(3); cell-2 color(3)

# case 44: container=vconcat facet=none legend=bottom sec=none coord=cartesian marginal=density inset=none xlab=short page=short titles=tags interact=selection anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=vconcat facet=none legend=bottom sec=none coord=cartesian marginal=density inset=none xlab=short page=short titles=tags interact=selection anim=none
      warning: Not enough height for the panels: left out the cell x-axis titles, cell x tick labels (with their ticks), and cell legends.
      ! The panels still have almost no room.
      i Make the plot (or its composition cell) taller to keep them.
      cell-1-panel-1-1 {layer-1-point-g1}
      cell-1-marginal-top
      cell-1-marginal-right
      cell-1-axis-y-7
      cell-1-axis-title-y
      cell-2-panel-1-1 {layer-1-point-g2}
      cell-2-axis-y-16
      cell-2-axis-title-y
      pan: cell-1-panel-1-1, cell-2-panel-1-1
      text cell-1-axis-title-y: mpg
      text cell-2-axis-title-y: qsec
      text <root>: A | B
      key cell-1:p1-1:l1 (32)
      key cell-2:p1-1:l1 (32)
      model cell-1-panel-1-1 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
      model cell-1-axis-y-7 (no meta)
      model cell-2-panel-1-1 cell=cell-2 cartesian=TRUE
        x: continuous identity aes=x data=[52, 335] grid=TRUE/TRUE
        y: continuous identity aes=y data=[14.5, 22.9] grid=TRUE/TRUE
      model cell-2-axis-y-16 (no meta)
      meta cell-1:p1-1:l1: legend=32 cond=32 join=32
      meta cell-2:p1-1:l1: legend=32 cond=32 join=32
      cond: cell-1:pick:color, cell-2:pick:color
      lint scales: cell-1 color(3); cell-2 color(3)

# case 45: container=fallback facet=none legend=inside sec=none coord=cartesian marginal=density inset=panel xlab=short page=narrow titles=none interact=tooltip anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=fallback facet=none legend=inside sec=none coord=cartesian marginal=density inset=panel xlab=short page=narrow titles=none interact=tooltip anim=none
      warning: Not enough width for the panels: left out the cell y-axis titles, inset y-axis title, inset y tick labels (with their ticks), inset x-axis title, and inset x tick labels (with their ticks).
      ! The panels still have almost no room.
      i Make the plot (or its composition cell) wider, or the inset wider, to keep them.
      cell-1-plot
        cell-1-plot-background
        cell-1-panel-area
          cell-1-panel-1-1 {layer-1-point-g1}
          cell-1-marginal-top
          cell-1-marginal-right
          cell-1-axis-y-3
          cell-1-axis-x-3
          cell-1-axis-title-x
          cell-1-legend-inside-anchor
            cell-1-legend
          cell-1-inset-1
            cell-1-inset-1-plot
              cell-1-inset-1-plot-background
              cell-1-inset-1-panel-area
                cell-1-inset-1-panel-1-1 {layer-1-bar-g2}
      cell-2-plot
        cell-2-plot-background
        cell-2-panel-area
          cell-2-panel-1-1 {layer-1-point-g3}
          cell-2-panel-1-2 {layer-1-point-g4}
          cell-2-panel-2-1 {layer-1-point-g5}
          cell-2-axis-y-2
          cell-2-axis-y-5
          cell-2-axis-x-3
          cell-2-axis-x-5
          cell-2-strip-1-1
          cell-2-strip-1-2
          cell-2-strip-2-1
          cell-2-axis-title-x
          cell-2-legend-inside-anchor
            cell-2-legend
      pan: cell-1-panel-1-1, cell-1-inset-1-panel-1-1, cell-2-panel-1-1, cell-2-panel-1-2, cell-2-panel-2-1
      text cell-1-axis-title-x: wt
      text cell-1-legend: cyl_f | 4 | 6 | 8
      text cell-1-inset-1-panel-area: Inset
      text cell-2-strip-1-1: 3
      text cell-2-strip-1-2: 4
      text cell-2-strip-2-1: 5
      text cell-2-axis-title-x: hp
      text cell-2-legend: cyl_f | 4 | 6 | 8
      key cell-1:p1-1:l1 (32)
      key cell-2:p1-1:l1 (15)
      key cell-2:p1-2:l1 (12)
      key cell-2:p2-1:l1 (5)
      key legend:color (6)
      model cell-1-plot-background (no meta)
      model cell-1-panel-1-1 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
      model cell-1-axis-y-3 (no meta)
      model cell-1-axis-x-3 (no meta)
      model cell-1-legend (no meta)
      model cell-1-inset-1-plot-background (no meta)
      model cell-1-inset-1-panel-1-1 cell=cell-1:inset-1 cartesian=TRUE
        x: continuous identity aes=x data=[8.72143, 35.5786] grid=TRUE/TRUE
        y: continuous identity aes=y data=[0, 8] grid=TRUE/TRUE
      model cell-2-plot-background (no meta)
      model cell-2-panel-1-1 cell=cell-2 cartesian=TRUE
        x: continuous identity aes=x data=[52, 335] grid=TRUE/TRUE
        y: continuous identity aes=y data=[14.5, 22.9] grid=TRUE/TRUE
      model cell-2-panel-1-2 cell=cell-2 cartesian=TRUE
        x: continuous identity aes=x data=[52, 335] grid=TRUE/TRUE
        y: continuous identity aes=y data=[14.5, 22.9] grid=TRUE/TRUE
      model cell-2-panel-2-1 cell=cell-2 cartesian=TRUE
        x: continuous identity aes=x data=[52, 335] grid=TRUE/TRUE
        y: continuous identity aes=y data=[14.5, 22.9] grid=TRUE/TRUE
      model cell-2-axis-y-2 (no meta)
      model cell-2-axis-y-5 (no meta)
      model cell-2-axis-x-3 (no meta)
      model cell-2-axis-x-5 (no meta)
      model cell-2-strip-1-1 (no meta)
      model cell-2-strip-1-2 (no meta)
      model cell-2-strip-2-1 (no meta)
      model cell-2-legend (no meta)
      meta cell-1:p1-1:l1: tooltip=32 legend=32 join=32
      meta cell-2:p1-1:l1: tooltip=15 legend=15 join=15
      meta cell-2:p1-2:l1: tooltip=12 legend=12 join=12
      meta cell-2:p2-1:l1: tooltip=5 legend=5 join=5
      meta legend:color: tooltip=6 legend_for=6
      lint scales: cell-1-inset-1 none; cell-1 color(3); cell-2 color(3)

# case 46: container=indep facet=none legend=collect sec=none coord=cartesian marginal=density inset=plot xlab=short page=normal titles=none interact=none anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=indep facet=none legend=collect sec=none coord=cartesian marginal=density inset=plot xlab=short page=normal titles=none interact=none anim=none
      cell-1-plot
        cell-1-plot-background
        cell-1-panel-area
          cell-1-panel-1-1 {layer-1-point-g1}
          cell-1-marginal-top
          cell-1-marginal-right
          cell-1-axis-y-3
          cell-1-axis-x-3
          cell-1-axis-title-y
          cell-1-axis-title-x
          cell-1-inset-1
            cell-1-inset-1-plot
              cell-1-inset-1-plot-background
              cell-1-inset-1-panel-area
                cell-1-inset-1-panel-1-1 {layer-1-bar-g2}
                cell-1-inset-1-axis-y-2
                cell-1-inset-1-axis-x-3
                cell-1-inset-1-axis-title-y
                cell-1-inset-1-axis-title-x
      cell-2-plot
        cell-2-plot-background
        cell-2-panel-area
          cell-2-panel-1-1 {layer-1-point-g3}
          cell-2-axis-y-1
          cell-2-axis-x-3
          cell-2-axis-title-y
          cell-2-axis-title-x
      legend
      pan: cell-1-panel-1-1, cell-1-inset-1-panel-1-1, cell-2-panel-1-1
      text cell-1-axis-title-y: mpg
      text cell-1-axis-title-x: wt
      text cell-1-inset-1-axis-title-y: count
      text cell-1-inset-1-axis-title-x: mpg
      text cell-1-inset-1-panel-area: Inset
      text cell-2-axis-title-y: qsec
      text cell-2-axis-title-x: hp
      text legend: cyl_f | 4 | 6 | 8
      model cell-1-plot-background (no meta)
      model cell-1-panel-1-1 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
      model cell-1-axis-y-3 (no meta)
      model cell-1-axis-x-3 (no meta)
      model cell-1-inset-1-plot-background (no meta)
      model cell-1-inset-1-panel-1-1 cell=cell-1:inset-1 cartesian=TRUE
        x: continuous identity aes=x data=[8.72143, 35.5786] grid=TRUE/TRUE
        y: continuous identity aes=y data=[0, 8] grid=TRUE/TRUE
      model cell-1-inset-1-axis-y-2 (no meta)
      model cell-1-inset-1-axis-x-3 (no meta)
      model cell-2-plot-background (no meta)
      model cell-2-panel-1-1 cell=cell-2 cartesian=TRUE
        x: continuous identity aes=x data=[52, 335] grid=TRUE/TRUE
        y: continuous identity aes=y data=[14.5, 22.9] grid=TRUE/TRUE
      model cell-2-axis-y-1 (no meta)
      model cell-2-axis-x-3 (no meta)
      model legend (no meta)
      lint scales: cell-1-inset-1 none; cell-1 color(3); cell-2 color(3)
      lint legends: legend(3)

# case 47: container=nested facet=none legend=nested_collect sec=none coord=cartesian marginal=density inset=panel xlab=long page=normal titles=titles interact=none anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=nested facet=none legend=nested_collect sec=none coord=cartesian marginal=density inset=panel xlab=long page=normal titles=titles interact=none anim=none
      warning: Not enough room for the panels: left out the inset title, inset x-axis title, inset x tick labels (with their ticks), and inset y-axis title.
      ! The panels still have almost no room.
      i Make the inset larger to keep them.
      cell-1-plot
        cell-1-plot-background
        cell-1-panel-area
          cell-1-panel-1-1 {layer-1-point-g1}
          cell-1-marginal-top
          cell-1-marginal-right
          cell-1-axis-y-3
          cell-1-axis-x-3
          cell-1-axis-title-y
          cell-1-axis-title-x
          cell-1-inset-1
            cell-1-inset-1-plot
              cell-1-inset-1-plot-background
              cell-1-inset-1-panel-area
                cell-1-inset-1-panel-1-1 {layer-1-bar-g2}
                cell-1-inset-1-axis-y-1
      cell-2-plot
        cell-2-plot-background
        cell-2-panel-area
          cell-2-panel-1-1 {layer-1-point-g3}
          cell-2-axis-y-1
          cell-2-axis-x-3
          cell-2-axis-title-y
          cell-2-axis-title-x
      comp-1-legend
      comp-3-legend
      cell-3-panel-1-1 {layer-1-point-g4}
      cell-3-axis-y-4
      cell-3-axis-x-3
      cell-3-axis-title-y
      cell-3-axis-title-x
      cell-4-panel-1-1 {layer-1-point-g5}
      cell-4-axis-y-12
      cell-4-axis-x-3
      cell-4-axis-title-y
      cell-4-axis-title-x
      pan: cell-1-panel-1-1, cell-1-inset-1-panel-1-1, cell-2-panel-1-1, cell-3-panel-1-1, cell-4-panel-1-1
      text <root>: A title | A subtitle | A caption
      text cell-1-axis-title-y: mpg
      text cell-1-axis-title-x: wt
      text cell-2-axis-title-y: qsec
      text cell-2-axis-title-x: hp
      text comp-1-legend: cyl_f | 4 | 6 | 8
      text comp-3-legend: cyl_f | 4 | 6 | 8
      text cell-3-axis-title-y: drat
      text cell-3-axis-title-x: disp
      text cell-4-axis-title-y: hp
      text cell-4-axis-title-x: qsec
      model cell-1-plot-background (no meta)
      model cell-1-panel-1-1 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
      model cell-1-axis-y-3 (no meta)
      model cell-1-axis-x-3 (no meta)
      model cell-1-inset-1-plot-background (no meta)
      model cell-1-inset-1-panel-1-1 cell=cell-1:inset-1 cartesian=TRUE
        x: continuous identity aes=x data=[8.72143, 35.5786] grid=TRUE/TRUE
        y: continuous identity aes=y data=[0, 8] grid=TRUE/TRUE
      model cell-1-inset-1-axis-y-1 (no meta)
      model cell-2-plot-background (no meta)
      model cell-2-panel-1-1 cell=cell-2 cartesian=TRUE
        x: continuous identity aes=x data=[52, 335] grid=TRUE/TRUE
        y: continuous identity aes=y data=[14.5, 22.9] grid=TRUE/TRUE
      model cell-2-axis-y-1 (no meta)
      model cell-2-axis-x-3 (no meta)
      model comp-1-legend (no meta)
      model comp-3-legend (no meta)
      model cell-3-panel-1-1 cell=cell-3 cartesian=TRUE
        x: continuous identity aes=x data=[71.1, 472] grid=TRUE/TRUE
        y: continuous identity aes=y data=[2.76, 4.93] grid=TRUE/TRUE
      model cell-3-axis-y-4 (no meta)
      model cell-3-axis-x-3 (no meta)
      model cell-4-panel-1-1 cell=cell-4 cartesian=TRUE
        x: continuous identity aes=x data=[14.5, 22.9] grid=TRUE/TRUE
        y: continuous identity aes=y data=[52, 335] grid=TRUE/TRUE
      model cell-4-axis-y-12 (no meta)
      model cell-4-axis-x-3 (no meta)
      lint scales: cell-1-inset-1 none; cell-1 color(3); cell-2 color(3); cell-3 color(3); cell-4 color(3)
      lint legends: comp-1-legend(3) comp-3-legend(3)

# case 49: container=vtable facet=none legend=right sec=none coord=cartesian marginal=none inset=none xlab=short page=mid titles=none interact=none anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=vtable facet=none legend=right sec=none coord=cartesian marginal=none inset=none xlab=short page=mid titles=none interact=none anim=none
      cell-1-plot
        cell-1-panel-area
          cell-1-panel-1-1 {layer-1-sparkline-g1, layer-1-sparkline-g2}
      cell-2-plot
        cell-2-panel-area
          cell-2-panel-1-1 {layer-1-sparkline-g3, layer-1-sparkline-g4}
      cell-3-plot
        cell-3-panel-area
          cell-3-panel-1-1 {layer-1-sparkline-g5, layer-1-sparkline-g6}
      pan: cell-1-panel-1-1, cell-2-panel-1-1, cell-3-panel-1-1
      text <root>: name | mean | trend | a | 3.1 | b | 5.4 | c | 2.2
      model cell-1-panel-1-1 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=x data=[1, 4] grid=FALSE/FALSE
        y: continuous identity aes=y data=[1, 5] grid=FALSE/FALSE
      model cell-2-panel-1-1 cell=cell-2 cartesian=TRUE
        x: continuous identity aes=x data=[1, 4] grid=FALSE/FALSE
        y: continuous identity aes=y data=[2, 4] grid=FALSE/FALSE
      model cell-3-panel-1-1 cell=cell-3 cartesian=TRUE
        x: continuous identity aes=x data=[1, 4] grid=FALSE/FALSE
        y: continuous identity aes=y data=[1, 5] grid=FALSE/FALSE
      lint scales: cell-1 none; cell-2 none; cell-3 none

# case 50: container=vtable facet=none legend=right sec=none coord=cartesian marginal=none inset=none xlab=short page=short titles=none interact=none anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=vtable facet=none legend=right sec=none coord=cartesian marginal=none inset=none xlab=short page=short titles=none interact=none anim=none
      cell-1-plot
        cell-1-panel-area
          cell-1-panel-1-1 {layer-1-sparkline-g1, layer-1-sparkline-g2}
      cell-2-plot
        cell-2-panel-area
          cell-2-panel-1-1 {layer-1-sparkline-g3, layer-1-sparkline-g4}
      cell-3-plot
        cell-3-panel-area
          cell-3-panel-1-1 {layer-1-sparkline-g5, layer-1-sparkline-g6}
      pan: cell-1-panel-1-1, cell-2-panel-1-1, cell-3-panel-1-1
      text <root>: name | mean | trend | a | 3.1 | b | 5.4 | c | 2.2
      model cell-1-panel-1-1 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=x data=[1, 4] grid=FALSE/FALSE
        y: continuous identity aes=y data=[1, 5] grid=FALSE/FALSE
      model cell-2-panel-1-1 cell=cell-2 cartesian=TRUE
        x: continuous identity aes=x data=[1, 4] grid=FALSE/FALSE
        y: continuous identity aes=y data=[2, 4] grid=FALSE/FALSE
      model cell-3-panel-1-1 cell=cell-3 cartesian=TRUE
        x: continuous identity aes=x data=[1, 4] grid=FALSE/FALSE
        y: continuous identity aes=y data=[1, 5] grid=FALSE/FALSE
      lint scales: cell-1 none; cell-2 none; cell-3 none

# case 51: container=vtable facet=none legend=right sec=none coord=cartesian marginal=none inset=none xlab=short page=narrow titles=none interact=none anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=vtable facet=none legend=right sec=none coord=cartesian marginal=none inset=none xlab=short page=narrow titles=none interact=none anim=none
      cell-1-plot
        cell-1-panel-area
          cell-1-panel-1-1 {layer-1-sparkline-g1, layer-1-sparkline-g2}
      cell-2-plot
        cell-2-panel-area
          cell-2-panel-1-1 {layer-1-sparkline-g3, layer-1-sparkline-g4}
      cell-3-plot
        cell-3-panel-area
          cell-3-panel-1-1 {layer-1-sparkline-g5, layer-1-sparkline-g6}
      pan: cell-1-panel-1-1, cell-2-panel-1-1, cell-3-panel-1-1
      text <root>: name | mean | trend | a | 3.1 | b | 5.4 | c | 2.2
      model cell-1-panel-1-1 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=x data=[1, 4] grid=FALSE/FALSE
        y: continuous identity aes=y data=[1, 5] grid=FALSE/FALSE
      model cell-2-panel-1-1 cell=cell-2 cartesian=TRUE
        x: continuous identity aes=x data=[1, 4] grid=FALSE/FALSE
        y: continuous identity aes=y data=[2, 4] grid=FALSE/FALSE
      model cell-3-panel-1-1 cell=cell-3 cartesian=TRUE
        x: continuous identity aes=x data=[1, 4] grid=FALSE/FALSE
        y: continuous identity aes=y data=[1, 5] grid=FALSE/FALSE
      lint scales: cell-1 none; cell-2 none; cell-3 none

# case 52: container=nested facet=wrap legend=nested_collect sec=x coord=fixed marginal=none inset=plot xlab=short page=short titles=tags interact=keys anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=nested facet=wrap legend=nested_collect sec=x coord=fixed marginal=none inset=plot xlab=short page=short titles=tags interact=keys anim=none
      warning: Not enough room for the panels: left out the cell secondary x axes, cell x-axis titles, cell x tick labels (with their ticks), cell y tick labels (with their ticks), cell y-axis titles, inset title, inset x-axis title, inset x tick labels (with their ticks), inset y-axis title, and inset y tick labels (with their ticks).
      ! The panels still have almost no room.
      i Make the plot (or its composition cell) larger, or the inset larger, to keep them.
      cell-1-plot
        cell-1-plot-background
        cell-1-panel-area
          cell-1-panel-1-1 {layer-1-point-g1}
          cell-1-panel-1-2 {layer-1-point-g2}
          cell-1-panel-1-3 {layer-1-point-g3}
          cell-1-strip-1-1
          cell-1-strip-1-2
          cell-1-strip-1-3
          cell-1-axis-title-y
          cell-1-inset-1
            cell-1-inset-1-plot
              cell-1-inset-1-plot-background
              cell-1-inset-1-panel-area
                cell-1-inset-1-panel-1-1 {layer-1-bar-g4}
      cell-2-plot
        cell-2-plot-background
        cell-2-panel-area
          cell-2-panel-1-1 {layer-1-point-g5}
      comp-1-legend
      cell-3-plot
        cell-3-plot-background
        cell-3-panel-area
          cell-3-panel-1-1 {layer-1-point-g6}
      cell-4-plot
        cell-4-plot-background
        cell-4-panel-area
          cell-4-panel-1-1 {layer-1-point-g7}
          cell-4-axis-y-1
          cell-4-axis-title-y
      comp-3-legend
      pan: cell-1-panel-1-1, cell-1-panel-1-2, cell-1-panel-1-3, cell-1-inset-1-panel-1-1, cell-2-panel-1-1, cell-3-panel-1-1, cell-4-panel-1-1
      text <root>: A | B
      text cell-1-strip-1-1: 3
      text cell-1-strip-1-2: 4
      text cell-1-strip-1-3: 5
      text cell-1-axis-title-y: mpg
      text comp-1-legend: cyl_f | 4 | 6 | 8
      text cell-4-axis-title-y: hp
      text comp-3-legend: cyl_f | 4 | 6 | 8
      key cell-1 (32)
      key cell-2 (32)
      key cell-3 (32)
      key cell-4 (32)
      key legend:color (6)
      model cell-1-plot-background (no meta)
      model cell-1-panel-1-1 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
      model cell-1-panel-1-2 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
      model cell-1-panel-1-3 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
      model cell-1-strip-1-1 (no meta)
      model cell-1-strip-1-2 (no meta)
      model cell-1-strip-1-3 (no meta)
      model cell-1-inset-1-plot-background (no meta)
      model cell-1-inset-1-panel-1-1 cell=cell-1:inset-1 cartesian=TRUE
        x: continuous identity aes=x data=[8.72143, 35.5786] grid=TRUE/TRUE
        y: continuous identity aes=y data=[0, 8] grid=TRUE/TRUE
      model cell-2-plot-background (no meta)
      model cell-2-panel-1-1 cell=cell-2 cartesian=TRUE
        x: continuous identity aes=x data=[52, 335] grid=TRUE/TRUE
        y: continuous identity aes=y data=[14.5, 22.9] grid=TRUE/TRUE
      model comp-1-legend (no meta)
      model cell-3-plot-background (no meta)
      model cell-3-panel-1-1 cell=cell-3 cartesian=TRUE
        x: continuous identity aes=x data=[71.1, 472] grid=TRUE/TRUE
        y: continuous identity aes=y data=[2.76, 4.93] grid=TRUE/TRUE
      model cell-4-plot-background (no meta)
      model cell-4-panel-1-1 cell=cell-4 cartesian=TRUE
        x: continuous identity aes=x data=[14.5, 22.9] grid=TRUE/TRUE
        y: continuous identity aes=y data=[52, 335] grid=TRUE/TRUE
      model cell-4-axis-y-1 (no meta)
      model comp-3-legend (no meta)
      meta cell-1: legend=32 join=32
      meta cell-2: legend=32 join=32
      meta cell-3: legend=32 join=32
      meta cell-4: legend=32 join=32
      meta legend:color: legend_for=6 tooltip=6
      lint scales: cell-1-inset-1 none; cell-1 color(3); cell-2 color(3); cell-3 color(3); cell-4 color(3)
      lint legends: comp-1-legend(3) comp-3-legend(3)

# case 53: container=nested facet=grid legend=nested_collect sec=y coord=cartesian marginal=none inset=none xlab=short page=narrow titles=none interact=selection anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=nested facet=grid legend=nested_collect sec=y coord=cartesian marginal=none inset=none xlab=short page=narrow titles=none interact=selection anim=none
      warning: Not enough width for the panels: left out the figure legend, cell secondary y axes, cell y-axis titles, and cell y tick labels (with their ticks).
      ! The panels still have almost no room.
      i Make the plot (or its composition cell) wider to keep them.
      cell-1-plot
        cell-1-plot-background
        cell-1-panel-area
          cell-1-panel-1-1 {layer-1-point-g1}
          cell-1-panel-1-2 {layer-1-point-g2}
          cell-1-panel-1-3
          cell-1-panel-2-1
          cell-1-panel-2-2 {layer-1-point-g3}
          cell-1-panel-2-3 {layer-1-point-g4}
          cell-1-axis-x-3
          cell-1-axis-x-5
          cell-1-axis-x-7
          cell-1-strip-col-1
          cell-1-strip-col-2
          cell-1-strip-col-3
          cell-1-strip-row-1
          cell-1-strip-row-2
          cell-1-axis-title-x
      cell-2-plot
        cell-2-plot-background
        cell-2-panel-area
          cell-2-panel-1-1 {layer-1-point-g5}
          cell-2-axis-y-1
          cell-2-axis-x-3
          cell-2-axis-title-y
          cell-2-axis-title-x
      cell-3-panel-1-1 {layer-1-point-g6}
      cell-3-axis-x-3
      cell-3-axis-title-x
      cell-4-panel-1-1 {layer-1-point-g7}
      cell-4-axis-x-3
      cell-4-axis-title-x
      pan: cell-1-panel-1-1, cell-1-panel-1-2, cell-1-panel-1-3, cell-1-panel-2-1, cell-1-panel-2-2, cell-1-panel-2-3, cell-2-panel-1-1, cell-3-panel-1-1, cell-4-panel-1-1
      text cell-1-strip-col-1: 3
      text cell-1-strip-col-2: 4
      text cell-1-strip-col-3: 5
      text cell-1-strip-row-1: 0
      text cell-1-strip-row-2: 1
      text cell-1-axis-title-x: wt
      text cell-2-axis-title-y: qsec
      text cell-2-axis-title-x: hp
      text cell-3-axis-title-x: disp
      text cell-4-axis-title-x: qsec
      key cell-1:p1-1:l1 (15)
      key cell-1:p1-2:l1 (4)
      key cell-1:p2-2:l1 (8)
      key cell-1:p2-3:l1 (5)
      key cell-2:p1-1:l1 (32)
      key cell-3:p1-1:l1 (32)
      key cell-4:p1-1:l1 (32)
      model cell-1-plot-background (no meta)
      model cell-1-panel-1-1 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
      model cell-1-panel-1-2 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
      model cell-1-panel-1-3 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
      model cell-1-panel-2-1 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
      model cell-1-panel-2-2 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
      model cell-1-panel-2-3 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
      model cell-1-axis-x-3 (no meta)
      model cell-1-axis-x-5 (no meta)
      model cell-1-axis-x-7 (no meta)
      model cell-1-strip-col-1 (no meta)
      model cell-1-strip-col-2 (no meta)
      model cell-1-strip-col-3 (no meta)
      model cell-1-strip-row-1 (no meta)
      model cell-1-strip-row-2 (no meta)
      model cell-2-plot-background (no meta)
      model cell-2-panel-1-1 cell=cell-2 cartesian=TRUE
        x: continuous identity aes=x data=[52, 335] grid=TRUE/TRUE
        y: continuous identity aes=y data=[14.5, 22.9] grid=TRUE/TRUE
      model cell-2-axis-y-1 (no meta)
      model cell-2-axis-x-3 (no meta)
      model cell-3-panel-1-1 cell=cell-3 cartesian=TRUE
        x: continuous identity aes=x data=[71.1, 472] grid=TRUE/TRUE
        y: continuous identity aes=y data=[2.76, 4.93] grid=TRUE/TRUE
      model cell-3-axis-x-3 (no meta)
      model cell-4-panel-1-1 cell=cell-4 cartesian=TRUE
        x: continuous identity aes=x data=[14.5, 22.9] grid=TRUE/TRUE
        y: continuous identity aes=y data=[52, 335] grid=TRUE/TRUE
      model cell-4-axis-x-3 (no meta)
      meta cell-1:p1-1:l1: legend=15 cond=15 join=15
      meta cell-1:p1-2:l1: legend=4 cond=4 join=4
      meta cell-1:p2-2:l1: legend=8 cond=8 join=8
      meta cell-1:p2-3:l1: legend=5 cond=5 join=5
      meta cell-2:p1-1:l1: legend=32 cond=32 join=32
      meta cell-3:p1-1:l1: legend=32 cond=32 join=32
      meta cell-4:p1-1:l1: legend=32 cond=32 join=32
      cond: cell-1:pick:color, cell-2:pick:color, cell-3:pick:color, cell-4:pick:color
      lint scales: cell-1 color(3); cell-2 color(3); cell-3 color(3); cell-4 color(3)

# case 61: container=single facet=none legend=right sec=none coord=cartesian marginal=none inset=none xlab=long page=short titles=tags interact=none anim=states

    Code
      cat(lines, sep = "\n")
    Output
      container=single facet=none legend=right sec=none coord=cartesian marginal=none inset=none xlab=long page=short titles=tags interact=none anim=states
      warning: Some keyframes will cut rather than tween.
      * "3 -> 4", "4 -> 5", and "5 -> 3": some marks cannot be matched between the states (an unkeyed decoration that comes and goes, or a line or path whose number of points changes and cannot be morphed), so they switch halfway through instead of moving.
      i Marks are matched by their identity (see `animate()`); one that is only in one state fades in or out.
      warning: Not enough height for the panels: left out the x-axis title.
      i Make the plot (or its composition cell) taller to keep them.
      -- frame 1
      plot
        plot-background
        panel-area
          panel-1-1 {layer-1-point-g1, layer-2-line-g2, layer-2-line-g3, layer-2-line-g4}
          axis-y-2
          axis-x-3
          axis-title-y
          legend
      pan: panel-1-1
      text axis-title-y: mpg
      text legend: cyl_f | 4 | 6 | 8
      text panel-area: A
      key <bare> (26)
      -- frame 3
      plot
        plot-background
        panel-area
          panel-1-1 {layer-1-point-g1, layer-2-line-g2, layer-2-line-g3, layer-2-line-g4}
          axis-y-2
          axis-x-3
          axis-title-y
          legend
      pan: panel-1-1
      text axis-title-y: mpg
      text legend: cyl_f | 4 | 6 | 8
      text panel-area: A
      key <bare> (18)
      -- keyframe first
      model plot-background (no meta)
      model panel-1-1 cartesian=TRUE
        x: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
      model axis-y-2 (no meta)
      model axis-x-3 (no meta)
      model legend (no meta)
      -- keyframe last
      model plot-background (no meta)
      model panel-1-1 cartesian=TRUE
        x: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
      model axis-y-2 (no meta)
      model axis-x-3 (no meta)
      model legend (no meta)
      lint scales: color(3)

# case 72: container=single facet=none legend=right sec=none coord=cartesian marginal=none inset=none xlab=short page=mid titles=titles interact=none anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=single facet=none legend=right sec=none coord=cartesian marginal=none inset=none xlab=short page=mid titles=titles interact=none anim=none
      plot
        plot-background
        panel-area
          panel-1-1 {layer-1-point-g1}
          axis-y-3
          axis-x-3
          axis-title-y
          axis-title-x
          legend
      pan: panel-1-1
      text axis-title-y: mpg
      text axis-title-x: wt
      text legend: cyl_f | 4 | 6 | 8
      text panel-area: A title | A subtitle | A caption
      model plot-background (no meta)
      model panel-1-1 cartesian=TRUE
        x: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
      model axis-y-3 (no meta)
      model axis-x-3 (no meta)
      model legend (no meta)
      lint scales: color(3)

# case 73: container=single facet=none legend=right sec=none coord=cartesian marginal=none inset=none xlab=short page=h0.95 titles=none interact=none anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=single facet=none legend=right sec=none coord=cartesian marginal=none inset=none xlab=short page=h0.95 titles=none interact=none anim=none
      plot
        plot-background
        panel-area
          panel-1-1 {layer-1-point-g1}
          axis-y-1
          axis-x-3
          axis-title-y
          axis-title-x
          legend
      pan: panel-1-1
      text axis-title-y: mpg
      text axis-title-x: wt
      text legend: cyl_f | 4 | 6 | 8
      model plot-background (no meta)
      model panel-1-1 cartesian=TRUE
        x: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
      model axis-y-1 (no meta)
      model axis-x-3 (no meta)
      model legend (no meta)
      lint scales: color(3)

# case 74: container=indep facet=none legend=right sec=none coord=cartesian marginal=none inset=none xlab=short page=h1.15 titles=titles interact=none anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=indep facet=none legend=right sec=none coord=cartesian marginal=none inset=none xlab=short page=h1.15 titles=titles interact=none anim=none
      warning: Not enough height for the panels: left out the figure caption, figure subtitle, and figure title.
      i Make the plot (or its composition cell) taller to keep them.
      cell-1-plot
        cell-1-plot-background
        cell-1-panel-area
          cell-1-panel-1-1 {layer-1-point-g1}
          cell-1-axis-y-1
          cell-1-axis-x-3
          cell-1-axis-title-y
          cell-1-axis-title-x
          cell-1-legend
      cell-2-plot
        cell-2-plot-background
        cell-2-panel-area
          cell-2-panel-1-1 {layer-1-point-g2}
          cell-2-axis-y-1
          cell-2-axis-x-3
          cell-2-axis-title-y
          cell-2-axis-title-x
          cell-2-legend
      pan: cell-1-panel-1-1, cell-2-panel-1-1
      text cell-1-axis-title-y: mpg
      text cell-1-axis-title-x: wt
      text cell-1-legend: cyl_f | 4 | 6 | 8
      text cell-2-axis-title-y: qsec
      text cell-2-axis-title-x: hp
      text cell-2-legend: cyl_f | 4 | 6 | 8
      model cell-1-plot-background (no meta)
      model cell-1-panel-1-1 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
      model cell-1-axis-y-1 (no meta)
      model cell-1-axis-x-3 (no meta)
      model cell-1-legend (no meta)
      model cell-2-plot-background (no meta)
      model cell-2-panel-1-1 cell=cell-2 cartesian=TRUE
        x: continuous identity aes=x data=[52, 335] grid=TRUE/TRUE
        y: continuous identity aes=y data=[14.5, 22.9] grid=TRUE/TRUE
      model cell-2-axis-y-1 (no meta)
      model cell-2-axis-x-3 (no meta)
      model cell-2-legend (no meta)
      lint scales: cell-1 color(3); cell-2 color(3)

# case 75: container=hconcat facet=none legend=right sec=none coord=cartesian marginal=none inset=none xlab=short page=mid titles=titles interact=none anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=hconcat facet=none legend=right sec=none coord=cartesian marginal=none inset=none xlab=short page=mid titles=titles interact=none anim=none
      cell-1-panel-1-1 {layer-1-point-g1}
      cell-1-axis-y-6
      cell-1-axis-x-3
      cell-1-axis-title-y
      cell-1-axis-title-x
      cell-1-legend
      cell-2-panel-1-1 {layer-1-point-g2}
      cell-2-axis-y-6
      cell-2-axis-x-8
      cell-2-axis-title-y
      cell-2-axis-title-x
      cell-2-legend
      pan: cell-1-panel-1-1, cell-2-panel-1-1
      text <root>: A title | A subtitle | A caption
      text cell-1-axis-title-y: mpg
      text cell-1-axis-title-x: wt
      text cell-1-legend: cyl_f | 4 | 6 | 8
      text cell-2-axis-title-y: qsec
      text cell-2-axis-title-x: hp
      text cell-2-legend: cyl_f | 4 | 6 | 8
      model cell-1-panel-1-1 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
      model cell-1-axis-y-6 (no meta)
      model cell-1-axis-x-3 (no meta)
      model cell-1-legend (no meta)
      model cell-2-panel-1-1 cell=cell-2 cartesian=TRUE
        x: continuous identity aes=x data=[52, 335] grid=TRUE/TRUE
        y: continuous identity aes=y data=[14.5, 22.9] grid=TRUE/TRUE
      model cell-2-axis-y-6 (no meta)
      model cell-2-axis-x-8 (no meta)
      model cell-2-legend (no meta)
      lint scales: cell-1 color(3); cell-2 color(3)

# case 76: container=fallback facet=none legend=bottom sec=none coord=cartesian marginal=none inset=none xlab=short page=mid titles=titles interact=none anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=fallback facet=none legend=bottom sec=none coord=cartesian marginal=none inset=none xlab=short page=mid titles=titles interact=none anim=none
      warning: Not enough height for the panels: left out the figure caption, figure subtitle, figure title, cell x-axis titles, cell x tick labels (with their ticks), and cell legends.
      i Make the plot (or its composition cell) taller to keep them.
      cell-1-plot
        cell-1-plot-background
        cell-1-panel-area
          cell-1-panel-1-1 {layer-1-point-g1}
          cell-1-axis-y-1
          cell-1-axis-x-3
          cell-1-axis-title-y
          cell-1-axis-title-x
          cell-1-legend
      cell-2-plot
        cell-2-plot-background
        cell-2-panel-area
          cell-2-panel-1-1 {layer-1-point-g2}
          cell-2-panel-1-2 {layer-1-point-g3}
          cell-2-panel-2-1 {layer-1-point-g4}
          cell-2-axis-y-2
          cell-2-axis-y-5
          cell-2-strip-1-1
          cell-2-strip-1-2
          cell-2-strip-2-1
          cell-2-axis-title-y
      pan: cell-1-panel-1-1, cell-2-panel-1-1, cell-2-panel-1-2, cell-2-panel-2-1
      text cell-1-axis-title-y: mpg
      text cell-1-axis-title-x: wt
      text cell-1-legend: cyl_f | 4 | 6 | 8
      text cell-2-strip-1-1: 3
      text cell-2-strip-1-2: 4
      text cell-2-strip-2-1: 5
      text cell-2-axis-title-y: qsec
      model cell-1-plot-background (no meta)
      model cell-1-panel-1-1 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
      model cell-1-axis-y-1 (no meta)
      model cell-1-axis-x-3 (no meta)
      model cell-1-legend (no meta)
      model cell-2-plot-background (no meta)
      model cell-2-panel-1-1 cell=cell-2 cartesian=TRUE
        x: continuous identity aes=x data=[52, 335] grid=TRUE/TRUE
        y: continuous identity aes=y data=[14.5, 22.9] grid=TRUE/TRUE
      model cell-2-panel-1-2 cell=cell-2 cartesian=TRUE
        x: continuous identity aes=x data=[52, 335] grid=TRUE/TRUE
        y: continuous identity aes=y data=[14.5, 22.9] grid=TRUE/TRUE
      model cell-2-panel-2-1 cell=cell-2 cartesian=TRUE
        x: continuous identity aes=x data=[52, 335] grid=TRUE/TRUE
        y: continuous identity aes=y data=[14.5, 22.9] grid=TRUE/TRUE
      model cell-2-axis-y-2 (no meta)
      model cell-2-axis-y-5 (no meta)
      model cell-2-strip-1-1 (no meta)
      model cell-2-strip-1-2 (no meta)
      model cell-2-strip-2-1 (no meta)
      lint scales: cell-1 color(3); cell-2 color(3)

# case 77: container=hconcat facet=none legend=right sec=none coord=cartesian marginal=none inset=none xlab=xlong page=tall titles=none interact=none anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=hconcat facet=none legend=right sec=none coord=cartesian marginal=none inset=none xlab=xlong page=tall titles=none interact=none anim=none
      cell-1-panel-1-1 {layer-1-point-g1}
      cell-1-axis-y-4
      cell-1-axis-x-3
      cell-1-axis-title-y
      cell-1-axis-title-x
      cell-1-legend
      cell-2-panel-1-1 {layer-1-point-g2}
      cell-2-axis-y-4
      cell-2-axis-x-8
      cell-2-axis-title-y
      cell-2-axis-title-x
      cell-2-legend
      pan: cell-1-panel-1-1, cell-2-panel-1-1
      text cell-1-axis-title-y: mpg
      text cell-1-axis-title-x: wt
      text cell-1-legend: cyl_f | 4 | 6 | 8
      text cell-2-axis-title-y: qsec
      text cell-2-axis-title-x: hp
      text cell-2-legend: cyl_f | 4 | 6 | 8
      model cell-1-panel-1-1 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
      model cell-1-axis-y-4 (no meta)
      model cell-1-axis-x-3 (no meta)
      model cell-1-legend (no meta)
      model cell-2-panel-1-1 cell=cell-2 cartesian=TRUE
        x: continuous identity aes=x data=[52, 335] grid=TRUE/TRUE
        y: continuous identity aes=y data=[14.5, 22.9] grid=TRUE/TRUE
      model cell-2-axis-y-4 (no meta)
      model cell-2-axis-x-8 (no meta)
      model cell-2-legend (no meta)
      lint scales: cell-1 color(3); cell-2 color(3)

# case 78: container=single facet=wrap legend=right sec=none coord=cartesian marginal=none inset=none xlab=xlong page=tall titles=none interact=none anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=single facet=wrap legend=right sec=none coord=cartesian marginal=none inset=none xlab=xlong page=tall titles=none interact=none anim=none
      plot
        plot-background
        panel-area
          panel-1-1 {layer-1-point-g1}
          panel-1-2 {layer-1-point-g2}
          panel-1-3 {layer-1-point-g3}
          axis-y-2
          axis-x-3
          axis-x-5
          axis-x-7
          strip-1-1
          strip-1-2
          strip-1-3
          axis-title-y
          axis-title-x
          legend
      pan: panel-1-1, panel-1-2, panel-1-3
      text strip-1-1: 3
      text strip-1-2: 4
      text strip-1-3: 5
      text axis-title-y: mpg
      text axis-title-x: wt
      text legend: cyl_f | 4 | 6 | 8
      model plot-background (no meta)
      model panel-1-1 cartesian=TRUE
        x: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
      model panel-1-2 cartesian=TRUE
        x: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
      model panel-1-3 cartesian=TRUE
        x: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
      model axis-y-2 (no meta)
      model axis-x-3 (no meta)
      model axis-x-5 (no meta)
      model axis-x-7 (no meta)
      model strip-1-1 (no meta)
      model strip-1-2 (no meta)
      model strip-1-3 (no meta)
      model legend (no meta)
      lint scales: color(3)

# case 96: container=legend_columns facet=none legend=right sec=none coord=cartesian marginal=none inset=none xlab=short page=h3 titles=none interact=none anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=legend_columns facet=none legend=right sec=none coord=cartesian marginal=none inset=none xlab=short page=h3 titles=none interact=none anim=none
      legend
      cell-1-panel-1-1 {layer-1-point-g1}
      cell-1-axis-y-6
      cell-1-axis-x-3
      cell-1-axis-title-y
      cell-1-axis-title-x
      cell-2-panel-1-1 {layer-1-point-g2}
      cell-2-axis-y-6
      cell-2-axis-x-8
      cell-2-axis-title-y
      cell-2-axis-title-x
      cell-3-panel-1-1 {layer-1-point-g3}
      cell-3-axis-y-6
      cell-3-axis-x-13
      cell-3-axis-title-y
      cell-3-axis-title-x
      pan: cell-1-panel-1-1, cell-2-panel-1-1, cell-3-panel-1-1
      text <root>: Figure title | A subtitle | cap
      text legend: f | a1 | a2 | a3 | a4 | a5 | f | b1 | b2 | b3 | b4 | b5 | f | c1 | c2 | c3 | c4 | c5
      text cell-1-axis-title-y: y
      text cell-1-axis-title-x: x
      text cell-2-axis-title-y: y
      text cell-2-axis-title-x: x
      text cell-3-axis-title-y: y
      text cell-3-axis-title-x: x
      model legend (no meta)
      model cell-1-panel-1-1 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=x data=[1, 5] grid=TRUE/TRUE
        y: continuous identity aes=y data=[1, 5] grid=TRUE/TRUE
      model cell-1-axis-y-6 (no meta)
      model cell-1-axis-x-3 (no meta)
      model cell-2-panel-1-1 cell=cell-2 cartesian=TRUE
        x: continuous identity aes=x data=[1, 5] grid=TRUE/TRUE
        y: continuous identity aes=y data=[1, 5] grid=TRUE/TRUE
      model cell-2-axis-y-6 (no meta)
      model cell-2-axis-x-8 (no meta)
      model cell-3-panel-1-1 cell=cell-3 cartesian=TRUE
        x: continuous identity aes=x data=[1, 5] grid=TRUE/TRUE
        y: continuous identity aes=y data=[1, 5] grid=TRUE/TRUE
      model cell-3-axis-y-6 (no meta)
      model cell-3-axis-x-13 (no meta)
      lint scales: cell-1 color(5); cell-2 color(5); cell-3 color(5)
      lint legends: legend(5+5+5)

# case 97: container=legend_columns_indep facet=none legend=right sec=none coord=cartesian marginal=none inset=none xlab=short page=h3 titles=none interact=none anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=legend_columns_indep facet=none legend=right sec=none coord=cartesian marginal=none inset=none xlab=short page=h3 titles=none interact=none anim=none
      cell-1-plot
        cell-1-plot-background
        cell-1-panel-area
          cell-1-panel-1-1 {layer-1-point-g1}
          cell-1-axis-y-1
          cell-1-axis-x-3
          cell-1-axis-title-y
          cell-1-axis-title-x
      cell-2-plot
        cell-2-plot-background
        cell-2-panel-area
          cell-2-panel-1-1 {layer-1-point-g2}
          cell-2-axis-y-1
          cell-2-axis-x-3
          cell-2-axis-title-y
          cell-2-axis-title-x
      cell-3-plot
        cell-3-plot-background
        cell-3-panel-area
          cell-3-panel-1-1 {layer-1-point-g3}
          cell-3-axis-y-1
          cell-3-axis-x-3
          cell-3-axis-title-y
          cell-3-axis-title-x
      legend
      pan: cell-1-panel-1-1, cell-2-panel-1-1, cell-3-panel-1-1
      text <root>: Figure title | A subtitle | cap
      text cell-1-axis-title-y: y
      text cell-1-axis-title-x: x
      text cell-2-axis-title-y: y
      text cell-2-axis-title-x: x
      text cell-3-axis-title-y: y
      text cell-3-axis-title-x: x
      text legend: f | a1 | a2 | a3 | a4 | a5 | f | b1 | b2 | b3 | b4 | b5 | f | c1 | c2 | c3 | c4 | c5
      model cell-1-plot-background (no meta)
      model cell-1-panel-1-1 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=x data=[1, 5] grid=TRUE/TRUE
        y: continuous identity aes=y data=[1, 5] grid=TRUE/TRUE
      model cell-1-axis-y-1 (no meta)
      model cell-1-axis-x-3 (no meta)
      model cell-2-plot-background (no meta)
      model cell-2-panel-1-1 cell=cell-2 cartesian=TRUE
        x: continuous identity aes=x data=[1, 5] grid=TRUE/TRUE
        y: continuous identity aes=y data=[1, 5] grid=TRUE/TRUE
      model cell-2-axis-y-1 (no meta)
      model cell-2-axis-x-3 (no meta)
      model cell-3-plot-background (no meta)
      model cell-3-panel-1-1 cell=cell-3 cartesian=TRUE
        x: continuous identity aes=x data=[1, 5] grid=TRUE/TRUE
        y: continuous identity aes=y data=[1, 5] grid=TRUE/TRUE
      model cell-3-axis-y-1 (no meta)
      model cell-3-axis-x-3 (no meta)
      model legend (no meta)
      lint scales: cell-1 color(5); cell-2 color(5); cell-3 color(5)
      lint legends: legend(5+5+5)

# case 98: container=weighted_rows facet=none legend=right sec=none coord=cartesian marginal=none inset=none xlab=short page=h2.8 titles=titles interact=none anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=weighted_rows facet=none legend=right sec=none coord=cartesian marginal=none inset=none xlab=short page=h2.8 titles=titles interact=none anim=none
      warning: Not enough height for the panels: left out the figure caption.
      i Make the plot (or its composition cell) taller to keep them.
      legend
      cell-1-panel-1-1 {layer-1-point-g1}
      cell-1-axis-y-6
      cell-1-axis-x-3
      cell-1-axis-title-y
      cell-1-axis-title-x
      cell-2-panel-1-1 {layer-1-point-g2}
      cell-2-axis-y-14
      cell-2-axis-x-3
      cell-2-axis-title-y
      cell-2-axis-title-x
      pan: cell-1-panel-1-1, cell-2-panel-1-1
      text <root>: Figure title | A subtitle | Cell title
      text legend: cyl_f | 4 | 6 | 8
      text cell-1-axis-title-y: mpg
      text cell-1-axis-title-x: wt
      text cell-2-axis-title-y: qsec
      text cell-2-axis-title-x: hp
      model legend (no meta)
      model cell-1-panel-1-1 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
      model cell-1-axis-y-6 (no meta)
      model cell-1-axis-x-3 (no meta)
      model cell-2-panel-1-1 cell=cell-2 cartesian=TRUE
        x: continuous identity aes=x data=[52, 335] grid=TRUE/TRUE
        y: continuous identity aes=y data=[14.5, 22.9] grid=TRUE/TRUE
      model cell-2-axis-y-14 (no meta)
      model cell-2-axis-x-3 (no meta)
      lint scales: cell-1 color(3); cell-2 color(3)
      lint legends: legend(3)

# case 99: container=thin_neighbour facet=none legend=right sec=none coord=cartesian marginal=none inset=none xlab=short page=h2.2 titles=none interact=none anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=thin_neighbour facet=none legend=right sec=none coord=cartesian marginal=none inset=none xlab=short page=h2.2 titles=none interact=none anim=none
      cell-1-panel-1-1 {layer-1-bar-g1}
      cell-1-axis-y-4
      cell-1-axis-x-3
      cell-1-axis-title-y
      cell-1-axis-title-x
      cell-2-panel-1-1 {layer-1-bar-g2}
      cell-2-axis-y-4
      cell-2-axis-x-8
      cell-2-axis-title-y
      cell-2-axis-title-x
      cell-3-panel-1-1 {layer-1-bar-g3}
      cell-3-axis-y-4
      cell-3-axis-x-13
      cell-3-axis-title-y
      cell-3-axis-title-x
      pan: cell-1-panel-1-1, cell-2-panel-1-1, cell-3-panel-1-1
      text cell-1-axis-title-y: v
      text cell-1-axis-title-x: k
      text cell-2-axis-title-y: v
      text cell-2-axis-title-x: k
      text cell-3-axis-title-y: v
      text cell-3-axis-title-x: k
      model cell-1-panel-1-1 cell=cell-1 cartesian=TRUE
        x: discrete identity aes=x levels=[Pneu mono ultra a volcano sis, Pneu mono ultra b volcano sis, Pneu mono ultra c volcano sis, Pneu mono ultra d volcano sis, Pneu mono ultra e volcano sis, Pneu mono ultra f volcano sis, Pneu mono ultra g volcano sis, Pneu mono ultra h volcano sis] data=[1, 8] grid=TRUE/FALSE
        y: continuous identity aes=y data=[0, 8] grid=TRUE/TRUE
      model cell-1-axis-y-4 (no meta)
      model cell-1-axis-x-3 (no meta)
      model cell-2-panel-1-1 cell=cell-2 cartesian=TRUE
        x: discrete identity aes=x levels=[Pneu mono ultra a volcano sis, Pneu mono ultra b volcano sis, Pneu mono ultra c volcano sis, Pneu mono ultra d volcano sis, Pneu mono ultra e volcano sis, Pneu mono ultra f volcano sis, Pneu mono ultra g volcano sis, Pneu mono ultra h volcano sis] data=[1, 8] grid=TRUE/FALSE
        y: continuous identity aes=y data=[0, 8] grid=TRUE/TRUE
      model cell-2-axis-y-4 (no meta)
      model cell-2-axis-x-8 (no meta)
      model cell-3-panel-1-1 cell=cell-3 cartesian=TRUE
        x: discrete identity aes=x levels=[Pneu mono ultra a volcano sis, Pneu mono ultra b volcano sis, Pneu mono ultra c volcano sis, Pneu mono ultra d volcano sis, Pneu mono ultra e volcano sis, Pneu mono ultra f volcano sis, Pneu mono ultra g volcano sis, Pneu mono ultra h volcano sis] data=[1, 8] grid=TRUE/FALSE
        y: continuous identity aes=y data=[0, 8] grid=TRUE/TRUE
      model cell-3-axis-y-4 (no meta)
      model cell-3-axis-x-13 (no meta)
      lint scales: cell-1 none; cell-2 none; cell-3 none

# ink: an SVG hash per case (macOS only)

    Code
      cat(paste(lm_ids, hashes), sep = "\n")
    Output
      case 01 b9d47d72aed0695ba3381cea70ae43a7
      case 02 521438d3024604455efe938c7f33d554
      case 03 521203dee6147dbe9d9a335a5c43ed24
      case 04 b733408f015a4fa762fd18b2514b73bd
      case 05 c0dfd7e99c2e289257518f2b97bb4906
      case 06 dea0adb20bb6c79671746909ca97fc64
      case 07 35afafcc8ed2a9bd4f95b9e3eddfb5a2
      case 08 2b7e5c60ec807357c08d7ca8dedd8ac0
      case 09 42df6f0d7376cc7ac92a216c320584d2
      case 10 7e7ce7d88ea9e2c57b113d5ac60a4797
      case 11 861a2cccf7a719ab049453641e1c82bc
      case 12 e7a32a2519868f90edfba58bd7f88f83
      case 13 4517fb47fc2e372b8971f3544d001800
      case 14 f9e5d3b9bd94720e2af30154e5ef6c81
      case 15 7c80c49be06e48611843f9b0df72ad71
      case 16 487536061af9a2c086da51194cc6f3ea
      case 17 84c34978d186282e99a890bb84959db6
      case 18 8d5b00110cbbca7a4104cc0cb662ce49
      case 19 3771321bc3edf65d018336efdcc5f3e8 e19d4848f0969fce5020188bc1537541
      case 20 7664dfbf4860eae3af5a658eda3fe586
      case 21 485c1046b0fe432690e03e00eb03a2bc
      case 22 0d214ec4fe28d75a862215f1e8d884bd
      case 23 acf3e7399469fa8289dbaf89c02f775b
      case 24 58af83847950f69ef594148e6ae0d8dc
      case 25 f76325588b4cede7c21d734b89ecf866
      case 26 cc386b681ab2a0f8076efc87be0a89a5
      case 27 504ce6b037de4658e6b7195822baca8d
      case 28 8e1b453ef56df2e57507a1100784f07b
      case 29 12cd20c5fd4923c26a2399ae9d1870c0
      case 30 7242202b03ad3da7570813c8d2613728
      case 31 15ebe4556da394b9a808004f5e37bc85
      case 32 ecb81247614c4f53cc99249d7d50c1f3
      case 33 dfea3757de8cf929fec5b9b8e77579c6
      case 34 9155a5992c93d48ab7b647da80e95036
      case 35 419044c80a75e60aa466ccc54536f810
      case 36 27a86f1897166385ccea145b47b16308 51938f12aa472dffb3d9ff30aad42815
      case 37 ba49994c09acd472c2e5370abbf5b352
      case 38 3fa12436d87dc265ad223fd4ab46f116 3cc719bcb93983450b5b30b7d1fb5305
      case 39 4f54bb25da2d74a04c870e89e902f58c 0e87084c92710c004e94014ebdad5417
      case 40 cce8cf04b7827e09e17c3900d5f3a270
      case 41 4366c6c9a0d24b16fdebe2e888c8271d
      case 42 0eed8d6105ab5541f9e470b0084bafd1 3b334f397711bed98b3d21ead9e73642
      case 43 769652ba17946d8bc3c7759cb271f500
      case 44 2aeba600a0c41273727c1d1c9839201a
      case 45 aed66675c38e39167cbe31a148de7e9f
      case 46 3ec8dacad10c1510b73d8ed5f253120e
      case 47 1def2c5a964c1608478b311fc9f04778
      case 48 435dea2974492421ef4f47148462bf62
      case 49 28625057ddfd1c8b87d29064ed342450
      case 50 d235b6e4f649f9023d750ca9cc7c33e7
      case 51 3d1e2e499653e5d482f8076371c93c37
      case 52 9581122bea71e0065b7dcbe8b4ece5a6
      case 53 ad2353a536d1131fb621361f32d0616e
      case 54 698c1d18b996b3599af80c47177967c4 21c6b888f75acbe51bf3050f623678a7
      case 55 d3e1ab3eb4ee21c3d2cd0ba4f8b3ad6f
      case 56 323b98a527670670d42df3103e61837e 383893151779e9fcf19a52e6c529358b
      case 57 c357a81c66f1fafa28381dfb966f60e0
      case 58 fd5cb8e815038e3ed0dcb388e7609a4e
      case 59 2e42bed44dcafea4cddd7d11709ba7cf
      case 60 7a4c162bf6bfb562267fd4b8dc2928b7
      case 61 809c4521c7dc9b5c491eb38a1a233750 83d2865f03ca10deeb80d53049a81f5e
      case 62 1386b2adcbd553c22eaaf1d8b87c39f3 a105481e30c90664c5f32ce24470f170
      case 63 error
      case 64 error
      case 65 error
      case 66 error
      case 67 error
      case 68 error
      case 69 error
      case 70 error
      case 71 error
      case 72 01a9124d4cfbd41ac904a350b24eeb87
      case 73 cca7b27c0374649309de4c63863db47e
      case 74 e718768692d9d2f79d6e03b0539432f1
      case 75 0c67aa912ee23ee0188e505fa4dada24
      case 76 664e460616daa306109c4c1671dcadea
      case 77 494fcdb35e163563ec2c1c1c86f8d03c
      case 78 904d2e070238d2be1fd4b42a0a0478b9
      case 79 89f08feee99bf41f7c7e3c71e62d1bd6
      case 80 5a3cc38d61652ae29cb5614acf6c00ed
      case 81 6450baec97bb73b648fad1b4b1d6f307
      case 82 bd5486d56eb359533814099aa3b9cdd6
      case 83 c36d318450e37ba185ea4b74fc2af5a2
      case 84 d922f1c4eb234e6c56031a9e31d544de
      case 85 bb69eb1d9bd015a7833ec1e1ff6086ac
      case 86 error
      case 87 1b889bfc20b04997f186c5eb43fa4db1
      case 88 d90daf1933065e0e9a9c8db73ccd5c2d 9dde99d12d70d57adee25d0c14e86c0c
      case 89 8825fa93aa03f4c6be2a0d3f9955dc40
      case 90 fdf11c719d3fe5c7cf419a90324b6f62
      case 91 714cb3125dbc9880e3e5778bdaf28b83
      case 92 391d069f9de87ff46d5349eed8002a0d
      case 93 edc4dec35059a3c5cc6d2c0aab8b2fde
      case 94 613382ebc9449a1f41aafa7d242db8f4
      case 95 6dca5c9ff89a52210581f01fcdb2df08
      case 96 2dc1ec9f65e61f017fa8e10ea5991bbe
      case 97 13c785c0d3493e552a691f310e807008
      case 98 ed8db651adbbf4b2e783fc54b531739a
      case 99 38c8afd54382ad3e9d9d82cb66c7ee25
      case 100 208cb8e5ef7d8e303ee942e6bc9ccf2c
      case 101 b9b45dd5a6d188cd18a91714977bd184
      case 102 df36eef45578fb34d849f716bd6dec89

