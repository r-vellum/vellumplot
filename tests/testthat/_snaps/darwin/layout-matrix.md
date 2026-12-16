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
          cell-1-panel-1-1 {layer-1-point-g1, layer-1-point-g2, layer-1-point-g3}
          cell-1-panel-1-2 {layer-1-point-g4, layer-1-point-g5}
          cell-1-panel-1-3 {layer-1-point-g6, layer-1-point-g7, layer-1-point-g8}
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
                cell-1-inset-1-panel-1-1 {layer-1-bar-g9}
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
      cell-1-panel-1-1 {layer-1-point-g1, layer-1-point-g2, layer-1-point-g3}
      cell-1-axis-x-3
      cell-1-axis-title-x
      cell-2-panel-1-1 {layer-1-point-g4, layer-1-point-g5, layer-1-point-g6}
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
      cell-1-panel-1-1 {layer-1-point-g1, layer-1-point-g2, layer-1-point-g3}
      cell-1-axis-y-4
      cell-1-axis-title-y
      cell-2-panel-1-1 {layer-1-point-g4, layer-1-point-g5, layer-1-point-g6}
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
          cell-1-panel-1-1 {layer-1-point-g1, layer-1-point-g2, layer-1-point-g3}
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
                cell-1-inset-1-panel-1-1 {layer-1-bar-g4}
      cell-2-plot
        cell-2-plot-background
        cell-2-panel-area
          cell-2-panel-1-1 {layer-1-point-g5, layer-1-point-g6, layer-1-point-g7}
          cell-2-panel-1-2 {layer-1-point-g8, layer-1-point-g9}
          cell-2-panel-2-1 {layer-1-point-g10, layer-1-point-g11, layer-1-point-g12}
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
      cell-1-panel-1-1 {layer-1-point-g1, layer-1-point-g2, layer-1-point-g3}
      cell-1-panel-1-2 {layer-1-point-g4, layer-1-point-g5}
      cell-1-panel-1-3
      cell-1-panel-2-1
      cell-1-panel-2-2 {layer-1-point-g6, layer-1-point-g7}
      cell-1-panel-2-3 {layer-1-point-g8, layer-1-point-g9, layer-1-point-g10}
      cell-1-strip-col-1
      cell-1-strip-col-2
      cell-1-strip-col-3
      cell-1-strip-row-1
      cell-1-strip-row-2
      cell-1-axis-title-y
      cell-1-legend
      cell-2-panel-1-1 {layer-1-point-g11, layer-1-point-g12, layer-1-point-g13}
      cell-2-panel-1-2 {layer-1-point-g14, layer-1-point-g15}
      cell-2-panel-2-1 {layer-1-point-g16, layer-1-point-g17, layer-1-point-g18}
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
          cell-1-panel-1-1 {layer-1-point-g1, layer-1-point-g2, layer-1-point-g3}
          cell-1-inset-1
            cell-1-inset-1-plot
              cell-1-inset-1-plot-background
              cell-1-inset-1-panel-area
                cell-1-inset-1-panel-1-1 {layer-1-bar-g4}
      cell-2-plot
        cell-2-plot-background
        cell-2-panel-area
          cell-2-panel-1-1 {layer-1-point-g5, layer-1-point-g6, layer-1-point-g7}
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
          cell-1-panel-1-1 {layer-1-point-g1, layer-1-point-g2, layer-1-point-g3}
          cell-1-panel-1-2 {layer-1-point-g4, layer-1-point-g5}
          cell-1-panel-1-3
          cell-1-panel-2-1
          cell-1-panel-2-2 {layer-1-point-g6, layer-1-point-g7}
          cell-1-panel-2-3 {layer-1-point-g8, layer-1-point-g9, layer-1-point-g10}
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
                cell-1-inset-1-panel-1-1 {layer-1-bar-g11}
                cell-1-inset-1-axis-x-3
                cell-1-inset-1-axis-title-x
      cell-2-plot
        cell-2-plot-background
        cell-2-panel-area
          cell-2-panel-1-1 {layer-1-point-g12, layer-1-point-g13, layer-1-point-g14}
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
          cell-1-panel-1-1 {layer-1-point-g1, layer-1-point-g2, layer-1-point-g3}
          cell-1-panel-1-2 {layer-1-point-g4, layer-1-point-g5}
          cell-1-panel-1-3 {layer-1-point-g6, layer-1-point-g7, layer-1-point-g8}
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
                cell-1-inset-1-panel-1-1 {layer-1-bar-g9}
      cell-2-plot
        cell-2-plot-background
        cell-2-panel-area
          cell-2-panel-1-1 {layer-1-point-g10, layer-1-point-g11, layer-1-point-g12}
          cell-2-axis-x-3
          cell-2-axis-title-x
          cell-2-legend-inside-anchor
            cell-2-legend
      cell-3-panel-1-1 {layer-1-point-g13, layer-1-point-g14, layer-1-point-g15}
      cell-3-axis-x-3
      cell-3-axis-title-x
      cell-3-legend-inside-anchor
        cell-3-legend
      cell-4-panel-1-1 {layer-1-point-g16, layer-1-point-g17, layer-1-point-g18}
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
      warning: Not enough height for the panels: left out the cell legends, cell secondary x axes, cell x-axis titles, cell x tick labels (with their ticks), cell secondary y tick labels (with their ticks), cell y-axis titles, and cell y tick labels (with their ticks).
      ! The panels still have almost no room.
      i Make the plot (or its composition cell) taller to keep them.
      cell-1-plot
        cell-1-plot-background
        cell-1-panel-area
          cell-1-panel-1-1 {layer-1-point-g1, layer-1-point-g2, layer-1-point-g3}
          cell-1-panel-1-2 {layer-1-point-g4, layer-1-point-g5}
          cell-1-panel-1-3
          cell-1-panel-2-1
          cell-1-panel-2-2 {layer-1-point-g6, layer-1-point-g7}
          cell-1-panel-2-3 {layer-1-point-g8, layer-1-point-g9, layer-1-point-g10}
          cell-1-strip-col-1
          cell-1-strip-col-2
          cell-1-strip-col-3
          cell-1-strip-row-1
          cell-1-strip-row-2
          cell-1-inset-1
            cell-1-inset-1-plot
              cell-1-inset-1-plot-background
              cell-1-inset-1-panel-area
                cell-1-inset-1-panel-1-1 {layer-1-bar-g11}
                cell-1-inset-1-axis-y-2
                cell-1-inset-1-axis-x-3
                cell-1-inset-1-axis-title-y
                cell-1-inset-1-axis-title-x
      cell-2-plot
        cell-2-plot-background
        cell-2-panel-area
          cell-2-panel-1-1 {layer-1-point-g12, layer-1-point-g13, layer-1-point-g14}
          cell-2-axis-y-1
          cell-2-axis-y2-1
          cell-2-axis-title-y
      cell-3-panel-1-1 {layer-1-point-g15, layer-1-point-g16, layer-1-point-g17}
      cell-3-axis-y-4
      cell-3-axis-y2-4
      cell-3-axis-title-y
      cell-4-panel-1-1 {layer-1-point-g18, layer-1-point-g19, layer-1-point-g20}
      cell-4-axis-y-12
      cell-4-axis-y2-12
      cell-4-axis-title-y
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
      text cell-3-axis-title-y: drat
      text cell-4-axis-title-y: hp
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
                mark-1-panel-1-1 {layer-1-point-g2, layer-1-point-g3, layer-1-point-g4}
                mark-1-panel-1-2 {layer-1-point-g5, layer-1-point-g6}
                mark-1-panel-1-3
                mark-1-panel-2-1
                mark-1-panel-2-2 {layer-1-point-g7, layer-1-point-g8}
                mark-1-panel-2-3 {layer-1-point-g9, layer-1-point-g10, layer-1-point-g11}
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
          panel-1-1 {layer-1-point-g1, layer-1-point-g2, layer-1-point-g3, layer-2-line-g4, layer-2-line-g5, layer-2-line-g6}
          axis-y-1
          axis-y2-1
          axis-title-y
          legend-inside-anchor
            legend
      pan: panel-1-1
      text axis-title-y: mpg
      text legend: cyl_f | 4 | 6 | 8
      key <bare> (26)
      key legend:color (3)
      -- frame 3
      plot
        plot-background
        panel-area
          panel-1-1 {layer-1-point-g1, layer-1-point-g2, layer-1-point-g3, layer-2-line-g4, layer-2-line-g5, layer-2-line-g6}
          axis-y-1
          axis-y2-1
          axis-title-y
          legend-inside-anchor
            legend
      pan: panel-1-1
      text axis-title-y: mpg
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
      cell-1-panel-1-1 {layer-1-point-g1, layer-1-point-g2, layer-1-point-g3}
      cell-1-axis-y-4
      cell-1-axis-x-3
      cell-1-axis-title-y
      cell-1-axis-title-x
      cell-2-panel-1-1 {layer-1-point-g4, layer-1-point-g5, layer-1-point-g6}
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
      cell-1-panel-1-1 {layer-1-point-g1, layer-1-point-g2, layer-1-point-g3}
      cell-1-axis-x-3
      cell-1-axis-x2-3
      cell-1-axis-title-x
      cell-1-axis-title-x2
      cell-2-panel-1-1 {layer-1-point-g4, layer-1-point-g5, layer-1-point-g6}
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
      cell-1-panel-1-1 {layer-1-point-g1, layer-1-point-g2, layer-1-point-g3}
      cell-1-axis-x-3
      cell-1-axis-title-x
      cell-2-panel-1-1 {layer-1-point-g4, layer-1-point-g5, layer-1-point-g6}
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
      cell-1-panel-1-1 {layer-1-point-g1, layer-1-point-g2, layer-1-point-g3}
      cell-1-axis-title-y
      cell-1-legend-inside-anchor
        cell-1-legend
      cell-2-panel-1-1 {layer-1-point-g4, layer-1-point-g5, layer-1-point-g6}
      cell-2-axis-title-y
      cell-2-legend-inside-anchor
        cell-2-legend
      pan: cell-1-panel-1-1, cell-2-panel-1-1
      text cell-1-axis-title-y: mpg
      text cell-1-legend: cyl_f | 4 | 6 | 8
      text cell-2-axis-title-y: qsec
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
          cell-1-panel-1-1 {layer-1-point-g1, layer-1-point-g2, layer-1-point-g3}
          cell-1-axis-y-3
          cell-1-axis-x-3
          cell-1-axis-x2-3
          cell-1-axis-title-x
          cell-1-axis-title-x2
          cell-1-inset-1
            cell-1-inset-1-plot
              cell-1-inset-1-plot-background
              cell-1-inset-1-panel-area
                cell-1-inset-1-panel-1-1 {layer-1-bar-g4}
      cell-2-plot
        cell-2-plot-background
        cell-2-panel-area
          cell-2-panel-1-1 {layer-1-point-g5, layer-1-point-g6, layer-1-point-g7}
          cell-2-panel-1-2 {layer-1-point-g8, layer-1-point-g9}
          cell-2-panel-2-1 {layer-1-point-g10, layer-1-point-g11, layer-1-point-g12}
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
          cell-1-panel-1-1 {layer-1-point-g1, layer-1-point-g2, layer-1-point-g3}
          cell-1-panel-1-2 {layer-1-point-g4, layer-1-point-g5}
          cell-1-panel-1-3 {layer-1-point-g6, layer-1-point-g7, layer-1-point-g8}
          cell-1-axis-y-2
          cell-1-strip-1-1
          cell-1-strip-1-2
          cell-1-strip-1-3
          cell-1-axis-title-y
          cell-1-inset-1
            cell-1-inset-1-plot
              cell-1-inset-1-plot-background
              cell-1-inset-1-panel-area
                cell-1-inset-1-panel-1-1 {layer-1-bar-g9}
      cell-2-plot
        cell-2-plot-background
        cell-2-panel-area
          cell-2-panel-1-1 {layer-1-point-g10, layer-1-point-g11, layer-1-point-g12}
          cell-2-panel-1-2 {layer-1-point-g13, layer-1-point-g14}
          cell-2-panel-2-1 {layer-1-point-g15, layer-1-point-g16, layer-1-point-g17}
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
          cell-1-panel-1-1 {layer-1-point-g1, layer-1-point-g2, layer-1-point-g3}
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
                cell-1-inset-1-panel-1-1 {layer-1-bar-g4}
      cell-2-plot
        cell-2-plot-background
        cell-2-panel-area
          cell-2-panel-1-1 {layer-1-point-g5, layer-1-point-g6, layer-1-point-g7}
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
          cell-1-panel-1-1 {layer-1-point-g1, layer-1-point-g2, layer-1-point-g3}
          cell-1-axis-y-1
          cell-1-axis-title-y
      cell-2-plot
        cell-2-plot-background
        cell-2-panel-area
          cell-2-panel-1-1 {layer-1-point-g4, layer-1-point-g5, layer-1-point-g6}
      cell-3-plot
        cell-3-plot-background
        cell-3-panel-area
          cell-3-panel-1-1 {layer-1-point-g7, layer-1-point-g8, layer-1-point-g9}
      cell-4-plot
        cell-4-plot-background
        cell-4-panel-area
          cell-4-panel-1-1 {layer-1-point-g10, layer-1-point-g11, layer-1-point-g12}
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
          cell-1-panel-1-1 {layer-1-point-g1, layer-1-point-g2, layer-1-point-g3}
          cell-1-inset-1
            cell-1-inset-1-plot
              cell-1-inset-1-plot-background
              cell-1-inset-1-panel-area
                cell-1-inset-1-panel-1-1 {layer-1-bar-g4}
      cell-2-plot
        cell-2-plot-background
        cell-2-panel-area
          cell-2-panel-1-1 {layer-1-point-g5, layer-1-point-g6, layer-1-point-g7}
      cell-3-plot
        cell-3-plot-background
        cell-3-panel-area
          cell-3-panel-1-1 {layer-1-point-g8, layer-1-point-g9, layer-1-point-g10}
      cell-4-plot
        cell-4-plot-background
        cell-4-panel-area
          cell-4-panel-1-1 {layer-1-point-g11, layer-1-point-g12, layer-1-point-g13}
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
                mark-1-panel-1-1 {layer-1-point-g2, layer-1-point-g3, layer-1-point-g4}
                mark-1-axis-y-2
                mark-1-axis-y2-2
                mark-1-axis-title-y
          axis-y-1
          axis-x-3
          axis-title-y
          axis-title-x
      pan: panel-1-1, mark-1-panel-1-1
      text mark-1-axis-title-y: mpg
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
          panel-1-1 {layer-1-point-g1, layer-1-point-g2, layer-1-point-g3, layer-2-line-g4, layer-2-line-g5, layer-2-line-g6}
          axis-y-3
          axis-x-3
          axis-y2-3
          axis-x2-3
          axis-title-y
          axis-title-x
          axis-title-x2
      pan: panel-1-1
      text axis-title-y: mpg
      text axis-title-x: wt
      text axis-title-x2: twice
      key <bare> (26)
      -- frame 3
      plot
        plot-background
        panel-area
          panel-1-1 {layer-1-point-g1, layer-1-point-g2, layer-1-point-g3, layer-2-line-g4, layer-2-line-g5, layer-2-line-g6}
          axis-y-3
          axis-x-3
          axis-y2-3
          axis-x2-3
          axis-title-y
          axis-title-x
          axis-title-x2
      pan: panel-1-1
      text axis-title-y: mpg
      text axis-title-x: wt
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
      cell-1-panel-1-1 {layer-1-point-g1, layer-1-point-g2, layer-1-point-g3}
      cell-1-axis-y-4
      cell-1-axis-x-3
      cell-1-axis-y2-4
      cell-1-axis-title-y
      cell-2-panel-1-1 {layer-1-point-g4, layer-1-point-g5, layer-1-point-g6}
      cell-2-axis-y-4
      cell-2-axis-x-10
      cell-2-axis-y2-4
      cell-2-axis-title-y
      pan: cell-1-panel-1-1, cell-2-panel-1-1
      text cell-1-axis-title-y: mpg
      text cell-2-axis-title-y: qsec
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
          panel-1-1 {layer-1-point-g1, layer-1-point-g2, layer-1-point-g3, layer-2-line-g4, layer-2-line-g5, layer-2-line-g6}
          panel-1-2 {layer-1-point-g1, layer-1-point-g2, layer-2-line-g3, layer-2-line-g4}
          panel-1-3
          panel-2-1
          panel-2-2 {layer-1-point-g5, layer-1-point-g6, layer-2-line-g7, layer-2-line-g8}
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
          panel-1-1 {layer-1-point-g1, layer-1-point-g2, layer-1-point-g3, layer-2-line-g4, layer-2-line-g5, layer-2-line-g6}
          panel-1-2
          panel-1-3
          panel-2-1
          panel-2-2
          panel-2-3 {layer-1-point-g1, layer-1-point-g2, layer-1-point-g3, layer-2-line-g4, layer-2-line-g5, layer-2-line-g6}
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
          cell-1-panel-1-1 {layer-1-point-g1, layer-1-point-g2, layer-1-point-g3}
          cell-1-legend-inside-anchor
            cell-1-legend
      cell-2-plot
        cell-2-plot-background
        cell-2-panel-area
          cell-2-panel-1-1 {layer-1-point-g4, layer-1-point-g5, layer-1-point-g6}
          cell-2-panel-1-2 {layer-1-point-g7, layer-1-point-g8}
          cell-2-panel-2-1 {layer-1-point-g9, layer-1-point-g10, layer-1-point-g11}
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
                mark-1-panel-1-1 {layer-1-point-g2, layer-1-point-g3, layer-1-point-g4}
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
      cell-1-panel-1-1 {layer-1-point-g1, layer-1-point-g2, layer-1-point-g3}
      cell-1-marginal-top
      cell-1-marginal-right
      cell-1-axis-y-7
      cell-1-axis-x-3
      cell-1-axis-title-y
      cell-1-axis-title-x
      cell-1-legend
      cell-2-panel-1-1 {layer-1-point-g4, layer-1-point-g5, layer-1-point-g6}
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
      cell-1-panel-1-1 {layer-1-point-g1, layer-1-point-g2, layer-1-point-g3}
      cell-1-marginal-top
      cell-1-marginal-right
      cell-1-axis-title-y
      cell-2-panel-1-1 {layer-1-point-g4, layer-1-point-g5, layer-1-point-g6}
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
          cell-1-panel-1-1 {layer-1-point-g1, layer-1-point-g2, layer-1-point-g3}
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
                cell-1-inset-1-panel-1-1 {layer-1-bar-g4}
      cell-2-plot
        cell-2-plot-background
        cell-2-panel-area
          cell-2-panel-1-1 {layer-1-point-g5, layer-1-point-g6, layer-1-point-g7}
          cell-2-panel-1-2 {layer-1-point-g8, layer-1-point-g9}
          cell-2-panel-2-1 {layer-1-point-g10, layer-1-point-g11, layer-1-point-g12}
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
          cell-1-panel-1-1 {layer-1-point-g1, layer-1-point-g2, layer-1-point-g3}
          cell-1-panel-1-2 {layer-1-point-g4, layer-1-point-g5}
          cell-1-panel-1-3 {layer-1-point-g6, layer-1-point-g7, layer-1-point-g8}
          cell-1-strip-1-1
          cell-1-strip-1-2
          cell-1-strip-1-3
          cell-1-inset-1
            cell-1-inset-1-plot
              cell-1-inset-1-plot-background
              cell-1-inset-1-panel-area
                cell-1-inset-1-panel-1-1 {layer-1-bar-g9}
                cell-1-inset-1-axis-y-2
                cell-1-inset-1-axis-x-3
                cell-1-inset-1-axis-title-y
                cell-1-inset-1-axis-title-x
      cell-2-plot
        cell-2-plot-background
        cell-2-panel-area
          cell-2-panel-1-1 {layer-1-point-g10, layer-1-point-g11, layer-1-point-g12}
      comp-1-legend
      cell-3-plot
        cell-3-plot-background
        cell-3-panel-area
          cell-3-panel-1-1 {layer-1-point-g13, layer-1-point-g14, layer-1-point-g15}
      cell-4-plot
        cell-4-plot-background
        cell-4-panel-area
          cell-4-panel-1-1 {layer-1-point-g16, layer-1-point-g17, layer-1-point-g18}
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
          cell-1-panel-1-1 {layer-1-point-g1, layer-1-point-g2, layer-1-point-g3}
          cell-1-panel-1-2 {layer-1-point-g4, layer-1-point-g5}
          cell-1-panel-1-3
          cell-1-panel-2-1
          cell-1-panel-2-2 {layer-1-point-g6, layer-1-point-g7}
          cell-1-panel-2-3 {layer-1-point-g8, layer-1-point-g9, layer-1-point-g10}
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
          cell-2-panel-1-1 {layer-1-point-g11, layer-1-point-g12, layer-1-point-g13}
          cell-2-axis-x-3
          cell-2-axis-title-x
      cell-3-panel-1-1 {layer-1-point-g14, layer-1-point-g15, layer-1-point-g16}
      cell-3-axis-x-3
      cell-3-axis-title-x
      cell-4-panel-1-1 {layer-1-point-g17, layer-1-point-g18, layer-1-point-g19}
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
          panel-1-1 {layer-1-point-g1, layer-1-point-g2, layer-1-point-g3, layer-2-line-g4, layer-2-line-g5, layer-2-line-g6}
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
          panel-1-1 {layer-1-point-g1, layer-1-point-g2, layer-1-point-g3, layer-2-line-g4, layer-2-line-g5, layer-2-line-g6}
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
          panel-1-1 {layer-1-point-g1, layer-1-point-g2, layer-1-point-g3}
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
          panel-1-1 {layer-1-point-g1, layer-1-point-g2, layer-1-point-g3}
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
          cell-1-panel-1-1 {layer-1-point-g1, layer-1-point-g2, layer-1-point-g3}
          cell-1-axis-y-1
          cell-1-axis-x-3
          cell-1-axis-title-y
          cell-1-axis-title-x
          cell-1-legend
      cell-2-plot
        cell-2-plot-background
        cell-2-panel-area
          cell-2-panel-1-1 {layer-1-point-g4, layer-1-point-g5, layer-1-point-g6}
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
      cell-1-panel-1-1 {layer-1-point-g1, layer-1-point-g2, layer-1-point-g3}
      cell-1-axis-y-5
      cell-1-axis-x-3
      cell-1-axis-title-y
      cell-1-axis-title-x
      cell-1-legend
      cell-2-panel-1-1 {layer-1-point-g4, layer-1-point-g5, layer-1-point-g6}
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
          cell-1-panel-1-1 {layer-1-point-g1, layer-1-point-g2, layer-1-point-g3}
          cell-1-axis-y-1
          cell-1-axis-x-3
          cell-1-axis-title-y
          cell-1-legend
      cell-2-plot
        cell-2-plot-background
        cell-2-panel-area
          cell-2-panel-1-1 {layer-1-point-g4, layer-1-point-g5, layer-1-point-g6}
          cell-2-panel-1-2 {layer-1-point-g7, layer-1-point-g8}
          cell-2-panel-2-1 {layer-1-point-g9, layer-1-point-g10, layer-1-point-g11}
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
      cell-1-panel-1-1 {layer-1-point-g1, layer-1-point-g2, layer-1-point-g3}
      cell-1-axis-y-4
      cell-1-axis-x-3
      cell-1-axis-title-y
      cell-1-axis-title-x
      cell-1-legend
      cell-2-panel-1-1 {layer-1-point-g4, layer-1-point-g5, layer-1-point-g6}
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
          panel-1-1 {layer-1-point-g1, layer-1-point-g2, layer-1-point-g3}
          panel-1-2 {layer-1-point-g4, layer-1-point-g5}
          panel-1-3 {layer-1-point-g6, layer-1-point-g7, layer-1-point-g8}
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
      cell-1-panel-1-1 {layer-1-point-g1, layer-1-point-g2, layer-1-point-g3, layer-1-point-g4, layer-1-point-g5}
      cell-1-axis-y-6
      cell-1-axis-x-3
      cell-1-axis-title-y
      cell-1-axis-title-x
      cell-2-panel-1-1 {layer-1-point-g6, layer-1-point-g7, layer-1-point-g8, layer-1-point-g9, layer-1-point-g10}
      cell-2-axis-y-6
      cell-2-axis-x-8
      cell-2-axis-title-y
      cell-2-axis-title-x
      cell-3-panel-1-1 {layer-1-point-g11, layer-1-point-g12, layer-1-point-g13, layer-1-point-g14, layer-1-point-g15}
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
          cell-1-panel-1-1 {layer-1-point-g1, layer-1-point-g2, layer-1-point-g3, layer-1-point-g4, layer-1-point-g5}
          cell-1-axis-y-2
          cell-1-axis-x-3
          cell-1-axis-title-y
          cell-1-axis-title-x
      cell-2-plot
        cell-2-plot-background
        cell-2-panel-area
          cell-2-panel-1-1 {layer-1-point-g6, layer-1-point-g7, layer-1-point-g8, layer-1-point-g9, layer-1-point-g10}
          cell-2-axis-y-2
          cell-2-axis-x-3
          cell-2-axis-title-y
          cell-2-axis-title-x
      cell-3-plot
        cell-3-plot-background
        cell-3-panel-area
          cell-3-panel-1-1 {layer-1-point-g11, layer-1-point-g12, layer-1-point-g13, layer-1-point-g14, layer-1-point-g15}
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
      cell-1-panel-1-1 {layer-1-point-g1, layer-1-point-g2, layer-1-point-g3}
      cell-1-axis-y-5
      cell-1-axis-x-3
      cell-1-axis-title-y
      cell-1-axis-title-x
      cell-2-panel-1-1 {layer-1-point-g4, layer-1-point-g5, layer-1-point-g6}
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
      case 01 1bbf7488ef0e1da3399bdfa6f13d0606
      case 02 a59dabb92a49e55006bc4b166eb39504
      case 03 17827cd5cc0caec9ef7229ab72cee345
      case 04 408e52e2637746cf61c9e427a7efe6e1
      case 05 bc9d2782a428e08028065e11eb59a30b
      case 06 60daf1fba719b39f0db955f04d6906a8
      case 07 cea7e049a2132109e37f2017145a24a5
      case 08 8dd6cb3c2480771cd407f5603a7050d7
      case 09 1b33ef0a1c1a6e0176777f876edf5f88
      case 10 0ea5e76387c18119159c6c24dedffffe
      case 11 bb99dd8f621e9034d26f1e3768fed9c7
      case 12 b02360a7bf1807bd291ca313f2d1aa23
      case 13 e2ce8224d2b1ffba8dd47b97540210c2
      case 14 9db743d8640667f7566134cad3e0febd
      case 15 235428a711883ba1a1b53d76ed9e0acb
      case 16 4c9cdd9c75be249fcfd9c3979b9a6a03
      case 17 019a61a1d120714545b11dbb28544b3a
      case 18 1bda1f3c1e4956416ce5ecd832041c75
      case 19 0a26ff16da158cf9ad164f34bb417d95 74d2df1300f86cb72c48ff6916bf4896
      case 20 deec17db43e6051344f4e51f1385618a
      case 21 23ac798e1adc9a11efa4b23bfa1a7cf8
      case 22 2e2f35f155929a9f5415ecc939469a80
      case 23 fd81141f039297a2c502377da32b55a2
      case 24 5493d1063044400aa88d16a3a35a0232
      case 25 d6d96de4fdbf52f008f0865b26feb286
      case 26 44df176c57b8ebb95a11019f1aaec66e
      case 27 2796899137aebdadfe3e6128092d0b08
      case 28 b26f33f9af82315c9c4a66a3faa62164
      case 29 6e0bc1b83f102cc4d07ea39e5cf58f3e
      case 30 167f7476a740701e0caea59314c1b613
      case 31 9d62957e1a19c1e7b72c9412b46fb450
      case 32 99d714d4e44af0beed30dedff0d2a5eb
      case 33 1a5e21c0fe778152e78a6cc2d2b984b6
      case 34 c1d6276ef44f730af3e0ea48d70814f3
      case 35 62eb7d26b728ec32ccea420414a37f3e
      case 36 498d31947b62dca31e0356c9e1c32046 17da4a87e44df05ab9db2a088def993c
      case 37 6dd86d24e8799fde54766e2cbe3f7b75
      case 38 b9f1f115d40a2133a218a7f63a7bbe02 586813d272bf6ccf6902973675aa7803
      case 39 8fb2eeb5b7c50eb3a72fb0d7b6ef269e 8258a0730ba493e758fa7aa588c8b070
      case 40 83fc76140dec943207ec1542ddfc3a85
      case 41 43212e1de880f44b3fdb8219a608909c
      case 42 48edcaf9edc88b31b3ded0d19ad64cf6 64feb2a030811e699780f7a2cf384f27
      case 43 2898a9be096055b205d5d7451f2e0e92
      case 44 b17955d1e48f5d630e5d7154a7ca1cb1
      case 45 a1803acdc09631c36d49736f11c6f0b9
      case 46 d5ecaf0d0c103750e5ca85e69e199876
      case 47 e7c75702e7470ae46c81d402a44cc58e
      case 48 82c04603cb36a9b3003e5969f8472c6a
      case 49 7742e5ff16ad59fbc07a2dc9a0118ae6
      case 50 53f1844f837a0850af442760c6089f6d
      case 51 f029f46b6a636896e5effc8fae725147
      case 52 5390742fae2117800d1bb421d5eddd77
      case 53 02b5fb3c37094c4cf6081f92a4334c42
      case 54 6b7b1c2c946ceb5a8d88f16961194710 af188c0e0d6bc98d35087c4c418bada5
      case 55 7dc85934c82da00a252357c30b47a39f
      case 56 da155c6a120fc7c217d6eca97bb17338 a00ff6553cf727a1af443dc8429618a2
      case 57 5c1ca532fd02cb6c50c93aa3722847b3
      case 58 16f8167e69e42bd0aa6524bcce652894
      case 59 673abb3a19b437fc6fa9954f27553413
      case 60 0c2a527099f8517428b2913433acfd84
      case 61 27c253a3b07f3008da12924204692e84 7601ffae39c350a77c138bbb840270a9
      case 62 850783208ec3509a81f7c251ea74c1d0 a6ad96f02d4fca8e3179524a5c75818e
      case 63 error
      case 64 error
      case 65 error
      case 66 error
      case 67 error
      case 68 error
      case 69 error
      case 70 error
      case 71 error
      case 72 860fc9576b9d75c308b0cb27e2fbf383
      case 73 7a5c30f2abf3d5e4cb69ea850ea44292
      case 74 e56475bcb226a8faffb5543de181089c
      case 75 c7e34432f39044046745edbac02434ba
      case 76 e94576afb8648ddf3f642174b06df674
      case 77 7048360f746191a82135e20e9480c631
      case 78 a923d56fa80af9254ba801459d54f8c1
      case 79 7a1c7412817af2b97c381c40a766ae21
      case 80 3c5a23b72838e4897c15d6df7c4f0d5b
      case 81 ac4b0d79f4d1f09f69c5e3902e372f77
      case 82 0eca2e9b37e10378a76e54107b6e26c7
      case 83 90a7bf3335f0998569d3296eed9a9e87
      case 84 a7d74a09f4e2ebe4d3f4e21787d01a11
      case 85 0bfc1bee5cbe362f6986688b88f03626
      case 86 error
      case 87 1a60fea37941cfd1894d6a57524b9026
      case 88 76ee2b5b8cb03ae33b9249f2c7a5f211 a9ef662bb0f562580a7ae37439fc8bf4
      case 89 174e4044ba9e8f6df041d4fe171edf33
      case 90 61018319a4cdbaa5255da7eb9fe623e4
      case 91 e32c7fd64eeb9b3feb3f8ced7fbe05b1
      case 92 ff3451a9de76c9f730cc0deb0b46b01f
      case 93 bff78e2ef82aefc295ee8a76caa84096
      case 94 90815b2c5e6672c3a1e1a7dd8eca5085
      case 95 60251da417ff075fc70b2c776e35feca
      case 96 ae2ebe62623ae42a906b384124c4f30d
      case 97 2839b23463352958365aea006bffd2fe
      case 98 2d466982cf372841213da253c0b826b3
      case 99 ef2257e64dbcdc778c085fa10aac1af6
      case 100 3d5ee82ed354d415b1ddfce5499b5f55
      case 101 3ceacdc32036014d7ff4af5c7e467bb3
      case 102 9cca8bd8e443d4cb498b84eb7b4373dd

