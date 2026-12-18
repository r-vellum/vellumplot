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
      warning: Not enough room for the panels: left out the cell x-axis titles, cell x tick labels (with their ticks), cell legends, cell y tick labels (with their ticks), inset title, inset x-axis title, inset x tick labels (with their ticks), inset y-axis title, and inset y tick labels (with their ticks).
      ! The panels still have almost no room.
      i Make the plot (or its composition cell) taller, or the inset larger, to keep them.
      cell-1-plot
        cell-1-plot-background
        cell-1-panel-area
          cell-1-panel-1-1 {layer-1-sf-g1, layer-1-sf-g2, layer-1-sf-g3, layer-1-sf-g4}
          cell-1-panel-1-2 {layer-1-sf-g5, layer-1-sf-g6, layer-1-sf-g7, layer-1-sf-g8}
          cell-1-panel-1-3 {layer-1-sf-g9, layer-1-sf-g10, layer-1-sf-g11, layer-1-sf-g12}
          cell-1-panel-2-1 {layer-1-sf-g13, layer-1-sf-g14, layer-1-sf-g15, layer-1-sf-g16}
          cell-1-panel-2-2 {layer-1-sf-g17, layer-1-sf-g18, layer-1-sf-g19, layer-1-sf-g20}
          cell-1-panel-2-3 {layer-1-sf-g21, layer-1-sf-g22, layer-1-sf-g23, layer-1-sf-g24}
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
      model cell-1-strip-col-1 (no meta)
      model cell-1-strip-col-2 (no meta)
      model cell-1-strip-col-3 (no meta)
      model cell-1-strip-row-1 (no meta)
      model cell-1-strip-row-2 (no meta)
      model cell-1-inset-1-plot-background (no meta)
      model cell-1-inset-1-panel-1-1 cell=cell-1:inset-1 cartesian=TRUE
        x: continuous identity aes=x data=[8.72143, 35.5786] grid=TRUE/TRUE
        y: continuous identity aes=y data=[0, 8] grid=TRUE/TRUE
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
      warning: Not enough width for the panels: left out the cell secondary y axes, cell y-axis titles, cell y tick labels (with their ticks), and cell legends.
      i Make the plot (or its composition cell) wider to keep them.
      cell-1-panel-1-1 {layer-1-point-g1}
      cell-1-axis-x-3
      cell-1-axis-title-x
      cell-2-panel-1-1 {layer-1-point-g2}
      cell-2-axis-x-8
      cell-2-axis-title-x
      pan: cell-1-panel-1-1, cell-2-panel-1-1
      text cell-1-axis-title-x: wt
      text cell-2-axis-title-x: hp
      text <root>: A | B
      key cell-1:p1-1:l1 (32)
      key cell-2:p1-1:l1 (32)
      model cell-1-panel-1-1 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
      model cell-1-axis-x-3 (no meta)
      model cell-2-panel-1-1 cell=cell-2 cartesian=TRUE
        x: continuous identity aes=x data=[52, 335] grid=TRUE/TRUE
        y: continuous identity aes=y data=[14.5, 22.9] grid=TRUE/TRUE
      model cell-2-axis-x-8 (no meta)
      meta cell-1:p1-1:l1: tooltip=32 legend=32 join=32
      meta cell-2:p1-1:l1: tooltip=32 legend=32 join=32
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
      warning: Not enough room for the panels: left out the cell secondary y axes, cell y-axis titles, cell y tick labels (with their ticks), inset title, inset x-axis title, inset x tick labels (with their ticks), inset y-axis title, and inset y tick labels (with their ticks).
      ! The panels still have almost no room.
      i Make the plot (or its composition cell) wider, or the inset larger, to keep them.
      cell-1-plot
        cell-1-plot-background
        cell-1-panel-area
          cell-1-panel-1-1 {layer-1-point-g1}
          cell-1-axis-y-3
          cell-1-axis-x-3
          cell-1-axis-x2-3
          cell-1-axis-title-x
          cell-1-axis-title-x2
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
      warning: Not enough room for the panels: left out the cell angle and radius labels, inset title, inset x-axis title, inset x tick labels (with their ticks), inset y-axis title, and inset y tick labels (with their ticks).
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
      legend
      pan: cell-1-inset-1-panel-1-1
      text <root>: A | B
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

# case 11: container=indep facet=grid legend=none sec=x coord=fixed marginal=none inset=plot xlab=long page=normal titles=tags interact=tooltip anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=indep facet=grid legend=none sec=x coord=fixed marginal=none inset=plot xlab=long page=normal titles=tags interact=tooltip anim=none
      warning: Not enough room for the panels: left out the cell secondary x axes, cell x tick labels (with their ticks), cell y-axis titles, cell y tick labels (with their ticks), inset title, inset y-axis title, and inset y tick labels (with their ticks).
      ! The panels still have almost no room.
      i Make the plot (or its composition cell) larger, or the inset larger, to keep them.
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
          cell-1-strip-col-1
          cell-1-strip-col-2
          cell-1-strip-col-3
          cell-1-strip-row-1
          cell-1-strip-row-2
          cell-1-axis-title-y
          cell-1-axis-title-x
          cell-1-inset-1
            cell-1-inset-1-plot
              cell-1-inset-1-plot-background
              cell-1-inset-1-panel-area
                cell-1-inset-1-panel-1-1 {layer-1-bar-g5}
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
      model cell-1-axis-y-2 (no meta)
      model cell-1-axis-y-4 (no meta)
      model cell-1-strip-col-1 (no meta)
      model cell-1-strip-col-2 (no meta)
      model cell-1-strip-col-3 (no meta)
      model cell-1-strip-row-1 (no meta)
      model cell-1-strip-row-2 (no meta)
      model cell-1-inset-1-plot-background (no meta)
      model cell-1-inset-1-panel-1-1 cell=cell-1:inset-1 cartesian=TRUE
        x: continuous identity aes=x data=[8.72143, 35.5786] grid=TRUE/TRUE
        y: continuous identity aes=y data=[0, 8] grid=TRUE/TRUE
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
      warning: Not enough height for the panels: left out the cell x-axis titles and cell x tick labels (with their ticks).
      i Make the plot (or its composition cell) taller to keep them.
      cell-1-plot
        cell-1-plot-background
        cell-1-panel-area
          cell-1-panel-1-1 {layer-1-sf-g1, layer-1-sf-g2, layer-1-sf-g3, layer-1-sf-g4, layer-1-sf-g5, layer-1-sf-g6, layer-1-sf-g7, layer-1-sf-g8, layer-1-sf-g9, layer-1-sf-g10, layer-1-sf-g11, layer-1-sf-g12, layer-1-sf-g13, layer-1-sf-g14, layer-1-sf-g15, layer-1-sf-g16, layer-1-sf-g17, layer-1-sf-g18, layer-1-sf-g19, layer-1-sf-g20, layer-1-sf-g21, layer-1-sf-g22, layer-1-sf-g23, layer-1-sf-g24}
          cell-1-axis-y-1
          cell-1-axis-title-y
      cell-2-plot
        cell-2-plot-background
        cell-2-panel-area
          cell-2-panel-1-1 {layer-1-sf-g25, layer-1-sf-g26, layer-1-sf-g27, layer-1-sf-g28, layer-1-sf-g29, layer-1-sf-g30, layer-1-sf-g31, layer-1-sf-g32, layer-1-sf-g33, layer-1-sf-g34, layer-1-sf-g35, layer-1-sf-g36, layer-1-sf-g37, layer-1-sf-g38, layer-1-sf-g39, layer-1-sf-g40, layer-1-sf-g41, layer-1-sf-g42, layer-1-sf-g43, layer-1-sf-g44, layer-1-sf-g45, layer-1-sf-g46, layer-1-sf-g47, layer-1-sf-g48}
          cell-2-axis-y-1
          cell-2-axis-title-y
      comp-1-legend
      cell-3-plot
        cell-3-plot-background
        cell-3-panel-area
          cell-3-panel-1-1 {layer-1-sf-g49, layer-1-sf-g50, layer-1-sf-g51, layer-1-sf-g52, layer-1-sf-g53, layer-1-sf-g54, layer-1-sf-g55, layer-1-sf-g56, layer-1-sf-g57, layer-1-sf-g58, layer-1-sf-g59, layer-1-sf-g60, layer-1-sf-g61, layer-1-sf-g62, layer-1-sf-g63, layer-1-sf-g64, layer-1-sf-g65, layer-1-sf-g66, layer-1-sf-g67, layer-1-sf-g68, layer-1-sf-g69, layer-1-sf-g70, layer-1-sf-g71, layer-1-sf-g72}
          cell-3-axis-y-1
          cell-3-axis-title-y
      cell-4-plot
        cell-4-plot-background
        cell-4-panel-area
          cell-4-panel-1-1 {layer-1-sf-g73, layer-1-sf-g74, layer-1-sf-g75, layer-1-sf-g76, layer-1-sf-g77, layer-1-sf-g78, layer-1-sf-g79, layer-1-sf-g80, layer-1-sf-g81, layer-1-sf-g82, layer-1-sf-g83, layer-1-sf-g84, layer-1-sf-g85, layer-1-sf-g86, layer-1-sf-g87, layer-1-sf-g88, layer-1-sf-g89, layer-1-sf-g90, layer-1-sf-g91, layer-1-sf-g92, layer-1-sf-g93, layer-1-sf-g94, layer-1-sf-g95, layer-1-sf-g96}
          cell-4-axis-y-1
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
      model cell-2-plot-background (no meta)
      model cell-2-panel-1-1 cell=cell-2 cartesian=TRUE
        x: continuous identity aes=x data=[-82.0778, -75.7732] grid=TRUE/TRUE
        y: continuous identity aes=y data=[35.8155, 36.5896] grid=TRUE/TRUE
      model cell-2-axis-y-1 (no meta)
      model comp-1-legend (no meta)
      model cell-3-plot-background (no meta)
      model cell-3-panel-1-1 cell=cell-3 cartesian=TRUE
        x: continuous identity aes=x data=[-82.0778, -75.7732] grid=TRUE/TRUE
        y: continuous identity aes=y data=[35.8155, 36.5896] grid=TRUE/TRUE
      model cell-3-axis-y-1 (no meta)
      model cell-4-plot-background (no meta)
      model cell-4-panel-1-1 cell=cell-4 cartesian=TRUE
        x: continuous identity aes=x data=[-82.0778, -75.7732] grid=TRUE/TRUE
        y: continuous identity aes=y data=[35.8155, 36.5896] grid=TRUE/TRUE
      model cell-4-axis-y-1 (no meta)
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
      warning: Not enough room for the panels: left out the cell vertical axis titles, cell vertical tick labels (with their ticks), inset title, inset x-axis title, inset x tick labels (with their ticks), inset y-axis title, and inset y tick labels (with their ticks).
      ! The panels still have almost no room.
      i Make the plot (or its composition cell) wider, or the inset larger, to keep them.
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
          cell-2-axis-x-3
          cell-2-axis-title-x
          cell-2-legend-inside-anchor
            cell-2-legend
      cell-3-panel-1-1 {layer-1-point-g6}
      cell-3-axis-x-3
      cell-3-axis-title-x
      cell-3-legend-inside-anchor
        cell-3-legend
      cell-4-panel-1-1 {layer-1-point-g7}
      cell-4-axis-x-3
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
      text cell-2-axis-title-x: qsec
      text cell-2-legend: cyl_f | 4 | 6 | 8
      text cell-3-axis-title-x: drat
      text cell-3-legend: cyl_f | 4 | 6 | 8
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
      model cell-2-axis-x-3 (no meta)
      model cell-2-legend (no meta)
      model cell-3-panel-1-1 cell=cell-3 cartesian=TRUE
        x: continuous identity aes=y data=[2.76, 4.93] grid=TRUE/TRUE
        y: continuous identity aes=x data=[71.1, 472] grid=TRUE/TRUE
      model cell-3-axis-x-3 (no meta)
      model cell-3-legend (no meta)
      model cell-4-panel-1-1 cell=cell-4 cartesian=TRUE
        x: continuous identity aes=y data=[52, 335] grid=TRUE/TRUE
        y: continuous identity aes=x data=[14.5, 22.9] grid=TRUE/TRUE
      model cell-4-axis-x-3 (no meta)
      model cell-4-legend (no meta)
      lint scales: cell-1-inset-1 none; cell-1 color(3); cell-2 color(3); cell-3 color(3); cell-4 color(3)

# case 14: container=nested facet=grid legend=collect sec=both coord=cartesian marginal=none inset=panel xlab=long page=mid titles=tags interact=none anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=nested facet=grid legend=collect sec=both coord=cartesian marginal=none inset=panel xlab=long page=mid titles=tags interact=none anim=none
      warning: Not enough height for the panels: left out the cell legends, cell secondary x axes, cell x-axis titles, cell x tick labels (with their ticks), cell secondary y tick labels (with their ticks), cell secondary y-axis titles, cell y-axis titles, and cell y tick labels (with their ticks).
      ! The panels still have almost no room.
      i Make the plot (or its composition cell) taller to keep them.
      cell-1-plot
        cell-1-plot-background
        cell-1-panel-area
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
          cell-1-inset-1
            cell-1-inset-1-plot
              cell-1-inset-1-plot-background
              cell-1-inset-1-panel-area
                cell-1-inset-1-panel-1-1 {layer-1-bar-g5}
                cell-1-inset-1-axis-y-2
                cell-1-inset-1-axis-x-3
                cell-1-inset-1-axis-title-y
                cell-1-inset-1-axis-title-x
      cell-2-plot
        cell-2-plot-background
        cell-2-panel-area
          cell-2-panel-1-1 {layer-1-point-g6}
          cell-2-axis-y-1
          cell-2-axis-y2-1
          cell-2-axis-title-y
          cell-2-axis-title-y2
      cell-3-panel-1-1 {layer-1-point-g7}
      cell-3-axis-y-4
      cell-3-axis-y2-4
      cell-3-axis-title-y
      cell-3-axis-title-y2
      cell-4-panel-1-1 {layer-1-point-g8}
      cell-4-axis-y-12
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
      text cell-1-inset-1-axis-title-y: count
      text cell-1-inset-1-axis-title-x: mpg
      text cell-1-inset-1-panel-area: Inset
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
      model cell-1-strip-col-1 (no meta)
      model cell-1-strip-col-2 (no meta)
      model cell-1-strip-col-3 (no meta)
      model cell-1-strip-row-1 (no meta)
      model cell-1-strip-row-2 (no meta)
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
      model cell-2-axis-y2-1 (no meta)
      model cell-3-panel-1-1 cell=cell-3 cartesian=TRUE
        x: continuous identity aes=x data=[71.1, 472] grid=TRUE/TRUE
        y: continuous identity aes=y data=[2.76, 4.93] grid=TRUE/TRUE
      model cell-3-axis-y-4 (no meta)
      model cell-3-axis-y2-4 (no meta)
      model cell-4-panel-1-1 cell=cell-4 cartesian=TRUE
        x: continuous identity aes=x data=[14.5, 22.9] grid=TRUE/TRUE
        y: continuous identity aes=y data=[52, 335] grid=TRUE/TRUE
      model cell-4-axis-y-12 (no meta)
      model cell-4-axis-y2-12 (no meta)
      model cell-4-legend (no meta)
      lint scales: cell-1-inset-1 none; cell-1 color(3); cell-2 color(3); cell-3 color(3); cell-4 color(3)

# case 16: container=as_mark facet=none legend=none sec=both coord=sf marginal=none inset=none xlab=short page=short titles=titles interact=keys anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=as_mark facet=none legend=none sec=both coord=sf marginal=none inset=none xlab=short page=short titles=titles interact=keys anim=none
      note: secondary axes left out: a map rejects them (VP-259)
      warning: Not enough height for the panels: left out the title and x-axis title.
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
      pan: panel-1-1, mark-1-panel-1-1
      text mark-1-panel-1-1: 82°W | 81°W | 80°W | 79°W | 78°W | 77°W | 76°W | 35.8°N | 36°N | 36.2°N | 36.4°N | 36.6°N
      text mark-1-axis-title-y: y
      text mark-1-axis-title-x: x
      text mark-1-panel-area: A title | A subtitle | A caption
      text axis-title-y: y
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
      warning: Not enough room for the panels: left out the x-axis title, mark plot secondary x tick labels (with their ticks), and mark plot x tick labels (with their ticks).
      i Make the plot (or its composition cell) taller, or the plot drawn as a mark wider (its `width` / `height`), to keep them.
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
      ! The panels still have almost no room.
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
      warning: Not enough width for the panels: left out the cell y-axis titles and cell y tick labels (with their ticks).
      i Make the plot (or its composition cell) wider to keep them.
      legend
      cell-1-panel-1-1 {layer-1-point-g1}
      cell-1-axis-x-3
      cell-1-axis-x2-3
      cell-1-axis-title-x
      cell-1-axis-title-x2
      cell-2-panel-1-1 {layer-1-point-g2}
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
      model cell-1-axis-x-3 (no meta)
      model cell-1-axis-x2-3 (no meta)
      model cell-2-panel-1-1 cell=cell-2 cartesian=TRUE
        x: continuous identity aes=x data=[52, 335] grid=TRUE/TRUE
        y: continuous identity aes=y data=[14.5, 22.9] grid=TRUE/TRUE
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
      warning: Not enough width for the panels: left out the cell vertical axis titles and cell vertical tick labels (with their ticks).
      i Make the plot (or its composition cell) wider to keep them.
      cell-1-panel-1-1 {layer-1-point-g1}
      cell-1-axis-x-3
      cell-1-axis-title-x
      cell-2-panel-1-1 {layer-1-point-g2}
      cell-2-axis-x-3
      cell-2-axis-title-x
      pan: cell-1-panel-1-1, cell-2-panel-1-1
      text cell-1-axis-title-x: mpg
      text cell-2-axis-title-x: qsec
      text <root>: A | B
      key cell-1 (32)
      key cell-2 (32)
      model cell-1-panel-1-1 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
        y: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
      model cell-1-axis-x-3 (no meta)
      model cell-2-panel-1-1 cell=cell-2 cartesian=TRUE
        x: continuous identity aes=y data=[14.5, 22.9] grid=TRUE/TRUE
        y: continuous identity aes=x data=[52, 335] grid=TRUE/TRUE
      model cell-2-axis-x-3 (no meta)
      meta cell-1: legend=32 join=32
      meta cell-2: legend=32 join=32
      lint scales: cell-1 color(3); cell-2 color(3)

# case 26: container=vconcat facet=none legend=inside sec=y coord=cartesian marginal=none inset=none xlab=short page=short titles=tags interact=none anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=vconcat facet=none legend=inside sec=y coord=cartesian marginal=none inset=none xlab=short page=short titles=tags interact=none anim=none
      warning: Not enough height for the panels: left out the cell x-axis titles, cell x tick labels (with their ticks), cell secondary y tick labels (with their ticks), and cell y tick labels (with their ticks).
      ! The panels still have almost no room.
      i Make the plot (or its composition cell) taller to keep them.
      cell-1-panel-1-1 {layer-1-point-g1}
      cell-1-axis-title-y
      cell-1-axis-title-y2
      cell-1-legend-inside-anchor
        cell-1-legend
      cell-2-panel-1-1 {layer-1-point-g2}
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
      model cell-1-legend (no meta)
      model cell-2-panel-1-1 cell=cell-2 cartesian=TRUE
        x: continuous identity aes=x data=[52, 335] grid=TRUE/TRUE
        y: continuous identity aes=y data=[14.5, 22.9] grid=TRUE/TRUE
      model cell-2-legend (no meta)
      lint scales: cell-1 color(3); cell-2 color(3)

# case 28: container=fallback facet=none legend=bottom sec=x coord=cartesian marginal=none inset=panel xlab=short page=narrow titles=tags interact=tooltip anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=fallback facet=none legend=bottom sec=x coord=cartesian marginal=none inset=panel xlab=short page=narrow titles=tags interact=tooltip anim=none
      warning: Not enough room for the panels: left out the cell legends, cell y-axis titles, cell y tick labels (with their ticks), inset title, inset x-axis title, inset y-axis title, inset y tick labels (with their ticks), and inset x tick labels (with their ticks).
      ! The panels still have almost no room.
      i Make the plot (or its composition cell) wider, or the inset larger, to keep them.
      cell-1-plot
        cell-1-plot-background
        cell-1-panel-area
          cell-1-panel-1-1 {layer-1-point-g1}
          cell-1-axis-y-3
          cell-1-axis-x-3
          cell-1-axis-x2-3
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
      warning: Not enough room for the panels: left out the inset title, inset x-axis title, inset x tick labels (with their ticks), inset y-axis title, and inset y tick labels (with their ticks).
      ! The panels still have almost no room.
      i Make the inset larger to keep them.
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
      warning: Not enough height for the panels: left out the mark plot x-axis title, mark plot x tick labels (with their ticks), and mark plot legend.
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
                mark-1-axis-y2-2
                mark-1-axis-title-y
                mark-1-axis-title-y2
          axis-y-1
          axis-x-3
          axis-title-y
          axis-title-x
      pan: panel-1-1, mark-1-panel-1-1
      text mark-1-axis-title-y: mpg
      text mark-1-axis-title-y2: mpg
      text mark-1-panel-area: A
      text axis-title-y: y
      text axis-title-x: x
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
      model mark-1-axis-y2-2 (no meta)
      model axis-y-1 (no meta)
      model axis-x-3 (no meta)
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
      warning: Not enough height for the panels: left out the cell secondary x axes and cell x-axis titles.
      i Make the plot (or its composition cell) taller to keep them.
      cell-1-panel-1-1 {layer-1-point-g1}
      cell-1-axis-y-4
      cell-1-axis-x-3
      cell-1-axis-y2-4
      cell-1-axis-title-y
      cell-1-axis-title-y2
      cell-2-panel-1-1 {layer-1-point-g2}
      cell-2-axis-y-4
      cell-2-axis-x-10
      cell-2-axis-y2-4
      cell-2-axis-title-y
      cell-2-axis-title-y2
      pan: cell-1-panel-1-1, cell-2-panel-1-1
      text cell-1-axis-title-y: mpg
      text cell-1-axis-title-y2: mpg
      text cell-2-axis-title-y: qsec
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
      warning: Not enough room for the panels: left out the angle and radius labels.
      i Make the plot (or its composition cell) larger to keep them.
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
      warning: Not enough height for the panels: left out the figure caption and figure subtitle.
      i Make the plot (or its composition cell) taller to keep them.
      cell-1-panel-1-1 {layer-1-point-g1}
      cell-1-marginal-top
      cell-1-marginal-right
      cell-1-axis-y-7
      cell-1-axis-x-3
      cell-1-axis-title-y
      cell-1-axis-title-x
      cell-1-legend
      cell-2-panel-1-1 {layer-1-point-g2}
      cell-2-axis-y-7
      cell-2-axis-x-10
      cell-2-axis-title-y
      cell-2-axis-title-x
      cell-2-legend
      pan: cell-1-panel-1-1, cell-2-panel-1-1
      text <root>: A title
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
      model cell-1-axis-y-7 (no meta)
      model cell-1-axis-x-3 (no meta)
      model cell-1-legend (no meta)
      model cell-2-panel-1-1 cell=cell-2 cartesian=TRUE
        x: continuous identity aes=x data=[52, 335] grid=TRUE/TRUE
        y: continuous identity aes=y data=[14.5, 22.9] grid=TRUE/TRUE
      model cell-2-axis-y-7 (no meta)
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
      warning: Not enough height for the panels: left out the cell x-axis titles, cell x tick labels (with their ticks), cell legends, and cell y tick labels (with their ticks).
      ! The panels still have almost no room.
      i Make the plot (or its composition cell) taller to keep them.
      cell-1-panel-1-1 {layer-1-point-g1}
      cell-1-marginal-top
      cell-1-marginal-right
      cell-1-axis-title-y
      cell-2-panel-1-1 {layer-1-point-g2}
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
      model cell-2-panel-1-1 cell=cell-2 cartesian=TRUE
        x: continuous identity aes=x data=[52, 335] grid=TRUE/TRUE
        y: continuous identity aes=y data=[14.5, 22.9] grid=TRUE/TRUE
      meta cell-1:p1-1:l1: legend=32 cond=32 join=32
      meta cell-2:p1-1:l1: legend=32 cond=32 join=32
      cond: cell-1:pick:color, cell-2:pick:color
      lint scales: cell-1 color(3); cell-2 color(3)

# case 45: container=fallback facet=none legend=inside sec=none coord=cartesian marginal=density inset=panel xlab=short page=narrow titles=none interact=tooltip anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=fallback facet=none legend=inside sec=none coord=cartesian marginal=density inset=panel xlab=short page=narrow titles=none interact=tooltip anim=none
      warning: Not enough room for the panels: left out the cell y-axis titles, cell y tick labels (with their ticks), inset title, inset x-axis title, inset y-axis title, inset y tick labels (with their ticks), and inset x tick labels (with their ticks).
      ! The panels still have almost no room.
      i Make the plot (or its composition cell) wider, or the inset larger, to keep them.
      cell-1-plot
        cell-1-plot-background
        cell-1-panel-area
          cell-1-panel-1-1 {layer-1-point-g1}
          cell-1-marginal-top
          cell-1-marginal-right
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

# case 47: container=nested facet=none legend=nested_collect sec=none coord=cartesian marginal=density inset=panel xlab=long page=normal titles=titles interact=none anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=nested facet=none legend=nested_collect sec=none coord=cartesian marginal=density inset=panel xlab=long page=normal titles=titles interact=none anim=none
      warning: Not enough room for the panels: left out the inset title, inset x-axis title, inset x tick labels (with their ticks), inset y-axis title, and inset y tick labels (with their ticks).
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
      warning: Not enough room for the panels: left out the cell secondary x axes, cell x-axis titles, cell x tick labels (with their ticks), cell y-axis titles, and cell y tick labels (with their ticks).
      ! The panels still have almost no room.
      i Make the plot (or its composition cell) larger to keep them.
      cell-1-plot
        cell-1-plot-background
        cell-1-panel-area
          cell-1-panel-1-1 {layer-1-point-g1}
          cell-1-panel-1-2 {layer-1-point-g2}
          cell-1-panel-1-3 {layer-1-point-g3}
          cell-1-strip-1-1
          cell-1-strip-1-2
          cell-1-strip-1-3
          cell-1-inset-1
            cell-1-inset-1-plot
              cell-1-inset-1-plot-background
              cell-1-inset-1-panel-area
                cell-1-inset-1-panel-1-1 {layer-1-bar-g4}
                cell-1-inset-1-axis-y-2
                cell-1-inset-1-axis-x-3
                cell-1-inset-1-axis-title-y
                cell-1-inset-1-axis-title-x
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
      comp-3-legend
      pan: cell-1-panel-1-1, cell-1-panel-1-2, cell-1-panel-1-3, cell-1-inset-1-panel-1-1, cell-2-panel-1-1, cell-3-panel-1-1, cell-4-panel-1-1
      text <root>: A | B
      text cell-1-strip-1-1: 3
      text cell-1-strip-1-2: 4
      text cell-1-strip-1-3: 5
      text cell-1-inset-1-axis-title-y: count
      text cell-1-inset-1-axis-title-x: mpg
      text cell-1-inset-1-panel-area: Inset
      text comp-1-legend: cyl_f | 4 | 6 | 8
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
      model cell-1-inset-1-axis-y-2 (no meta)
      model cell-1-inset-1-axis-x-3 (no meta)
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
          cell-2-axis-x-3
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
      warning: Not enough height for the panels: left out the x-axis title and x tick labels (with their ticks).
      i Make the plot (or its composition cell) taller to keep them.
      -- frame 1
      plot
        plot-background
        panel-area
          panel-1-1 {layer-1-point-g1, layer-2-line-g2, layer-2-line-g3, layer-2-line-g4}
          axis-y-2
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
      model legend (no meta)
      -- keyframe last
      model plot-background (no meta)
      model panel-1-1 cartesian=TRUE
        x: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
      model axis-y-2 (no meta)
      model legend (no meta)
      lint scales: color(3)

# case 72: container=single facet=none legend=right sec=none coord=cartesian marginal=none inset=none xlab=short page=mid titles=titles interact=none anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=single facet=none legend=right sec=none coord=cartesian marginal=none inset=none xlab=short page=mid titles=titles interact=none anim=none
      warning: Not enough height for the panels: left out the caption and subtitle.
      i Make the plot (or its composition cell) taller to keep them.
      plot
        plot-background
        panel-area
          panel-1-1 {layer-1-point-g1}
          axis-y-2
          axis-x-3
          axis-title-y
          axis-title-x
          legend
      pan: panel-1-1
      text axis-title-y: mpg
      text axis-title-x: wt
      text legend: cyl_f | 4 | 6 | 8
      text panel-area: A title
      model plot-background (no meta)
      model panel-1-1 cartesian=TRUE
        x: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
      model axis-y-2 (no meta)
      model axis-x-3 (no meta)
      model legend (no meta)
      lint scales: color(3)

# case 73: container=single facet=none legend=right sec=none coord=cartesian marginal=none inset=none xlab=short page=h0.95 titles=none interact=none anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=single facet=none legend=right sec=none coord=cartesian marginal=none inset=none xlab=short page=h0.95 titles=none interact=none anim=none
      warning: Not enough height for the panels: left out the x-axis title.
      i Make the plot (or its composition cell) taller to keep them.
      plot
        plot-background
        panel-area
          panel-1-1 {layer-1-point-g1}
          axis-y-1
          axis-x-3
          axis-title-y
          legend
      pan: panel-1-1
      text axis-title-y: mpg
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
      warning: Not enough height for the panels: left out the figure caption and figure subtitle.
      i Make the plot (or its composition cell) taller to keep them.
      cell-1-panel-1-1 {layer-1-point-g1}
      cell-1-axis-y-5
      cell-1-axis-x-3
      cell-1-axis-title-y
      cell-1-axis-title-x
      cell-1-legend
      cell-2-panel-1-1 {layer-1-point-g2}
      cell-2-axis-y-5
      cell-2-axis-x-8
      cell-2-axis-title-y
      cell-2-axis-title-x
      cell-2-legend
      pan: cell-1-panel-1-1, cell-2-panel-1-1
      text <root>: A title
      text cell-1-axis-title-y: mpg
      text cell-1-axis-title-x: wt
      text cell-1-legend: cyl_f | 4 | 6 | 8
      text cell-2-axis-title-y: qsec
      text cell-2-axis-title-x: hp
      text cell-2-legend: cyl_f | 4 | 6 | 8
      model cell-1-panel-1-1 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
      model cell-1-axis-y-5 (no meta)
      model cell-1-axis-x-3 (no meta)
      model cell-1-legend (no meta)
      model cell-2-panel-1-1 cell=cell-2 cartesian=TRUE
        x: continuous identity aes=x data=[52, 335] grid=TRUE/TRUE
        y: continuous identity aes=y data=[14.5, 22.9] grid=TRUE/TRUE
      model cell-2-axis-y-5 (no meta)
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
          cell-1-axis-y-2
          cell-1-axis-x-3
          cell-1-axis-title-y
          cell-1-axis-title-x
      cell-2-plot
        cell-2-plot-background
        cell-2-panel-area
          cell-2-panel-1-1 {layer-1-point-g2}
          cell-2-axis-y-2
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
      model cell-1-axis-y-2 (no meta)
      model cell-1-axis-x-3 (no meta)
      model cell-2-plot-background (no meta)
      model cell-2-panel-1-1 cell=cell-2 cartesian=TRUE
        x: continuous identity aes=x data=[1, 5] grid=TRUE/TRUE
        y: continuous identity aes=y data=[1, 5] grid=TRUE/TRUE
      model cell-2-axis-y-2 (no meta)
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
      warning: Not enough height for the panels: left out the figure caption and figure subtitle.
      i Make the plot (or its composition cell) taller to keep them.
      legend
      cell-1-panel-1-1 {layer-1-point-g1}
      cell-1-axis-y-5
      cell-1-axis-x-3
      cell-1-axis-title-y
      cell-1-axis-title-x
      cell-2-panel-1-1 {layer-1-point-g2}
      cell-2-axis-y-13
      cell-2-axis-x-3
      cell-2-axis-title-y
      cell-2-axis-title-x
      pan: cell-1-panel-1-1, cell-2-panel-1-1
      text <root>: Figure title | Cell title
      text legend: cyl_f | 4 | 6 | 8
      text cell-1-axis-title-y: mpg
      text cell-1-axis-title-x: wt
      text cell-2-axis-title-y: qsec
      text cell-2-axis-title-x: hp
      model legend (no meta)
      model cell-1-panel-1-1 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
      model cell-1-axis-y-5 (no meta)
      model cell-1-axis-x-3 (no meta)
      model cell-2-panel-1-1 cell=cell-2 cartesian=TRUE
        x: continuous identity aes=x data=[52, 335] grid=TRUE/TRUE
        y: continuous identity aes=y data=[14.5, 22.9] grid=TRUE/TRUE
      model cell-2-axis-y-13 (no meta)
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
      case 01 2831bb8b343eecd3ac2d7e3daff2d092
      case 02 23ec7cf196daa81a9c97eca8518d002e
      case 03 17827cd5cc0caec9ef7229ab72cee345
      case 04 c3d2b5eaf8bb2edbcdd51e122bb31379
      case 05 53ac340d323221101cb6b01a04c524ae
      case 06 b441ff364a44627be040dde266ed2ce9
      case 07 cea7e049a2132109e37f2017145a24a5
      case 08 7f56a3bfa176ddb4eca3fba1310adcfd
      case 09 b8b55e3046b301bf18b57032d3557ed8
      case 10 38e46d430ba8c965f6cba2a1f12203fd
      case 11 d20c41a93ce03b65375a8edf44575289
      case 12 b02360a7bf1807bd291ca313f2d1aa23
      case 13 734c9d486a351069b32995e4419fc6b2
      case 14 4bcc5e1d555038a2a47d148a0bde06d7
      case 15 235428a711883ba1a1b53d76ed9e0acb
      case 16 4c9cdd9c75be249fcfd9c3979b9a6a03
      case 17 2340b3dd57fa96de4cf1664ad5406de4
      case 18 3a0594e523e7bcb05d755b45e0454b00
      case 19 afd1ffd1f760524421da685ec2f358ac 3808b876591c3aab53449e575a62f161
      case 20 dd80bb5ff504697cae5ce4ad39e6c94f
      case 21 ba9e758c3080ed6082c5d05bd54ae6b2
      case 22 3065258d574c746dca00c885d7c2e203
      case 23 f5c9f9b11a6becea376698dd9e181a21
      case 24 6ab09981fdbbe7574a226811ec9930c2
      case 25 83074301c939143f41ec16bd16b4988e
      case 26 735dcdc68ddcb54c4cdaabd74f027dc7
      case 27 d1bb80a090898ed31db7921f059d2846
      case 28 bf8f7837edfbcde28d185a10241ead46
      case 29 8c7bb75e88197f6f320059e63be48998
      case 30 167f7476a740701e0caea59314c1b613
      case 31 9ea271ee23642a9bb01b4506195719a9
      case 32 868453a16cdd5e236d0a8082c2ec2af5
      case 33 9bcbefa8ac38a3def20972fdfa41cbd8
      case 34 a136882cd12675ca083d71329a7baaa5
      case 35 261a33625fc28159ba6b2f78651b5d2b
      case 36 88c08c72dda5a106e3acb0e197bef42f dd082b8b99d7683a2b2a5e53a46bc90e
      case 37 e6197baafa9b47481059b9a970c3ae20
      case 38 926963cf3cd53e620fc6096b29b394f8 c254fe35e25ba28f43fadf3b92f18d62
      case 39 ac5fa3137fa85975c3480fcb7c1c1aba 3505b1955457b2f800137ecdc7bf0072
      case 40 3712edf8a39b1ac5be4ece359b966c42
      case 41 04228cb3a14d3ce7aa6d8b9d0f531847
      case 42 94cc33fd04e88572060e1f87ad8fe198 7a6bbdd441efee4257ce9c9692ab85bc
      case 43 990721eb069d74143cde48df18f223e5
      case 44 57d61230173ab7879a80831d76af2846
      case 45 b106be7af1d3d338b195f57e99e09cb3
      case 46 9dd5b72676196cadcf17913c54045f41
      case 47 13dd495b083caafae950c184cb22effb
      case 48 cada24329f375a8bc42a1e79eec9049a
      case 49 7742e5ff16ad59fbc07a2dc9a0118ae6
      case 50 53f1844f837a0850af442760c6089f6d
      case 51 f029f46b6a636896e5effc8fae725147
      case 52 c3bf1db9f50e4ec651b120c4ac3c40b4
      case 53 525ab0b72c288f8e3fa780c217ed52f4
      case 54 4060c694f9b437e7e79730c464ad0282 e13e8c1cbe35fff01b04cc16d58f0452
      case 55 f39c6c458aa74a903a25ebe8ccd63b96
      case 56 da155c6a120fc7c217d6eca97bb17338 a00ff6553cf727a1af443dc8429618a2
      case 57 88179813c8b8cc6558c96bbe44bc0053
      case 58 16f8167e69e42bd0aa6524bcce652894
      case 59 90296adcf1613c3792e908dc8fadf599
      case 60 2a4020f7281630efa5b9dd3bd7a9b51f
      case 61 28002ac1f8c21a3199c136efce2c31aa 6cdd96e1f754ec2c1f7c408bf6fbbcf0
      case 62 77ddc8c56e0b67600ae40d60a44a590c 92a468461a9768b0e2719bed987a0be5
      case 63 error
      case 64 error
      case 65 error
      case 66 error
      case 67 error
      case 68 error
      case 69 error
      case 70 error
      case 71 error
      case 72 556892b136efa96b81dc278169cd8859
      case 73 aeac8d1e43ff3cb384d75310c8775d5e
      case 74 3a3d48af44ad0a4c75ccccaaf3b9ced2
      case 75 3b45706be734a6b47462d5485cca1ebc
      case 76 d0a87ba1fa7590353677be9b187fed9c
      case 77 ef139f129da6efc91852aeea27682f9e
      case 78 c17dde2b17c76afc9d9a54459e4249c0
      case 79 d0a3df5257b83811133ad17269002d4a
      case 80 b4b6a5a0a5cd3efb184e543a6aa563e9
      case 81 868dc47fa75900dbbcb418ee50a9e0f5
      case 82 0843bc7e6c407db3f4ebd252de7f5ff4
      case 83 90a7bf3335f0998569d3296eed9a9e87
      case 84 4ce18de942bf2398b99a87dd3412fc6b
      case 85 3ba7192d53c2ee50eb8c564a5bb1cffe
      case 86 error
      case 87 507f38b8598314a5f33c10bf815f83ba
      case 88 d0747a95ac0cc5f246f3cff012812ec0 3e00f3ef48cc5bab5653a7222caeee1b
      case 89 8cbdfa5f403fd53bfdf63204ba40e812
      case 90 bcfef35e23c309c6b62dadd62de9ea68
      case 91 c5992be1b9e5d11e9262671abe8925f0
      case 92 275f84025b6c046b4c6c85b3d2f7fa48
      case 93 af2eb2f9f94c060391684f5cb046f944
      case 94 51364584525c4260980041261ed234da
      case 95 75cb135f21512e137d9806cf569fbd0d
      case 96 f8e0317808ac23c2e5255a9a1409b026
      case 97 092e32a739da2fc16cd1d9270861013a
      case 98 9eeb7eec83b2a3f8f5a48a24c6cfc1ed
      case 99 ef2257e64dbcdc778c085fa10aac1af6
      case 100 3d5ee82ed354d415b1ddfce5499b5f55
      case 101 3a6d6261dc74316a2b74a18bfd8900b4
      case 102 1f71d403ca5e23bd90243315fbeda373

