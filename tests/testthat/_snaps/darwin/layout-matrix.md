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
      warning: Not enough height for the panels: left out the cell x tick labels (with their ticks), cell legends, inset title, inset x-axis title, inset x tick labels (with their ticks), and inset y-axis title.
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
          cell-1-inset-1
            cell-1-inset-1-plot
              cell-1-inset-1-plot-background
              cell-1-inset-1-panel-area
                cell-1-inset-1-panel-1-1 {layer-1-bar-g25}
                cell-1-inset-1-axis-y-1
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
      text cell-1-panel-area: A
      key cell-1:p1-1:l1 (4)
      key cell-1:p1-2:l1 (4)
      key cell-1:p1-3:l1 (4)
      key cell-1:p2-1:l1 (4)
      key cell-1:p2-2:l1 (4)
      key cell-1:p2-3:l1 (4)
      model cell-1-plot-background (no meta)
      model cell-1-panel-1-1 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=x data=[-82.0778, -75.7732] grid=TRUE/FALSE
        y: continuous identity aes=y data=[35.8155, 36.5896] grid=TRUE/FALSE
      model cell-1-panel-1-2 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=x data=[-82.0778, -75.7732] grid=TRUE/FALSE
        y: continuous identity aes=y data=[35.8155, 36.5896] grid=TRUE/FALSE
      model cell-1-panel-1-3 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=x data=[-82.0778, -75.7732] grid=TRUE/FALSE
        y: continuous identity aes=y data=[35.8155, 36.5896] grid=TRUE/FALSE
      model cell-1-panel-2-1 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=x data=[-82.0778, -75.7732] grid=TRUE/FALSE
        y: continuous identity aes=y data=[35.8155, 36.5896] grid=TRUE/FALSE
      model cell-1-panel-2-2 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=x data=[-82.0778, -75.7732] grid=TRUE/FALSE
        y: continuous identity aes=y data=[35.8155, 36.5896] grid=TRUE/FALSE
      model cell-1-panel-2-3 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=x data=[-82.0778, -75.7732] grid=TRUE/FALSE
        y: continuous identity aes=y data=[35.8155, 36.5896] grid=TRUE/FALSE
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
      warning: Not enough room for the panels: left out the cell secondary y axes, cell y-axis titles, cell y tick labels (with their ticks), inset title, inset y-axis title, and inset y tick labels (with their ticks).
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
                cell-1-inset-1-axis-title-x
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
      text cell-1-inset-1-axis-title-x: mpg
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

# case 07: container=fallback facet=wrap legend=none sec=y coord=sf marginal=none inset=panel xlab=long page=normal titles=none interact=selection anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=fallback facet=wrap legend=none sec=y coord=sf marginal=none inset=panel xlab=long page=normal titles=none interact=selection anim=none
      note: secondary axes left out: a map rejects them (VP-259)
      warning: Not enough room for the panels: left out the cell y tick labels (with their ticks), cell x tick labels (with their ticks), inset title, inset x-axis title, inset x tick labels (with their ticks), inset y-axis title, and inset y tick labels (with their ticks).
      ! The panels still have almost no room.
      i Make the plot (or its composition cell) wider, or the inset taller, to keep them.
      cell-1-plot
        cell-1-plot-background
        cell-1-panel-area
          cell-1-panel-1-1 {layer-1-sf-g1, layer-1-sf-g2, layer-1-sf-g3, layer-1-sf-g4, layer-1-sf-g5, layer-1-sf-g6, layer-1-sf-g7, layer-1-sf-g8}
          cell-1-panel-1-2 {layer-1-sf-g9, layer-1-sf-g10, layer-1-sf-g11, layer-1-sf-g12, layer-1-sf-g13, layer-1-sf-g14, layer-1-sf-g15, layer-1-sf-g16}
          cell-1-panel-1-3 {layer-1-sf-g17, layer-1-sf-g18, layer-1-sf-g19, layer-1-sf-g20, layer-1-sf-g21, layer-1-sf-g22, layer-1-sf-g23, layer-1-sf-g24}
          cell-1-strip-1-1
          cell-1-strip-1-2
          cell-1-strip-1-3
          cell-1-inset-1
            cell-1-inset-1-plot
              cell-1-inset-1-plot-background
              cell-1-inset-1-panel-area
                cell-1-inset-1-panel-1-1 {layer-1-bar-g25}
      cell-2-plot
        cell-2-plot-background
        cell-2-panel-area
          cell-2-panel-1-1 {layer-1-sf-g26, layer-1-sf-g27, layer-1-sf-g28, layer-1-sf-g29, layer-1-sf-g30, layer-1-sf-g31, layer-1-sf-g32, layer-1-sf-g33}
          cell-2-panel-1-2 {layer-1-sf-g34, layer-1-sf-g35, layer-1-sf-g36, layer-1-sf-g37, layer-1-sf-g38, layer-1-sf-g39, layer-1-sf-g40, layer-1-sf-g41}
          cell-2-panel-2-1 {layer-1-sf-g42, layer-1-sf-g43, layer-1-sf-g44, layer-1-sf-g45, layer-1-sf-g46, layer-1-sf-g47, layer-1-sf-g48, layer-1-sf-g49}
          cell-2-axis-y-2
          cell-2-axis-y-5
          cell-2-strip-1-1
          cell-2-strip-1-2
          cell-2-strip-2-1
      pan: cell-1-panel-1-1, cell-1-panel-1-2, cell-1-panel-1-3, cell-1-inset-1-panel-1-1, cell-2-panel-1-1, cell-2-panel-1-2, cell-2-panel-2-1
      text cell-1-panel-1-1: 82°W | 81°W | 80°W | 79°W | 78°W | 77°W | 76°W | 35.8°N | 36°N | 36.2°N | 36.4°N | 36.6°N
      text cell-1-panel-1-2: 82°W | 81°W | 80°W | 79°W | 78°W | 77°W | 76°W | 35.8°N | 36°N | 36.2°N | 36.4°N | 36.6°N
      text cell-1-panel-1-3: 82°W | 81°W | 80°W | 79°W | 78°W | 77°W | 76°W | 35.8°N | 36°N | 36.2°N | 36.4°N | 36.6°N
      text cell-1-strip-1-1: a
      text cell-1-strip-1-2: b
      text cell-1-strip-1-3: c
      text cell-2-panel-1-1: 82°W | 81°W | 80°W | 79°W | 78°W | 77°W | 76°W | 35.8°N | 36°N | 36.2°N | 36.4°N | 36.6°N
      text cell-2-panel-1-2: 82°W | 81°W | 80°W | 79°W | 78°W | 77°W | 76°W | 35.8°N | 36°N | 36.2°N | 36.4°N | 36.6°N
      text cell-2-panel-2-1: 82°W | 81°W | 80°W | 79°W | 78°W | 77°W | 76°W | 35.8°N | 36°N | 36.2°N | 36.4°N | 36.6°N
      text cell-2-strip-1-1: a
      text cell-2-strip-1-2: b
      text cell-2-strip-2-1: c
      key cell-1:p1-1:l1 (8)
      key cell-1:p1-2:l1 (8)
      key cell-1:p1-3:l1 (8)
      key cell-2:p1-1:l1 (8)
      key cell-2:p1-2:l1 (8)
      key cell-2:p2-1:l1 (8)
      model cell-1-plot-background (no meta)
      model cell-1-panel-1-1 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=x data=[-82.0778, -75.7732] grid=TRUE/FALSE
        y: continuous identity aes=y data=[35.8155, 36.5896] grid=TRUE/FALSE
      model cell-1-panel-1-2 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=x data=[-82.0778, -75.7732] grid=TRUE/FALSE
        y: continuous identity aes=y data=[35.8155, 36.5896] grid=TRUE/FALSE
      model cell-1-panel-1-3 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=x data=[-82.0778, -75.7732] grid=TRUE/FALSE
        y: continuous identity aes=y data=[35.8155, 36.5896] grid=TRUE/FALSE
      model cell-1-strip-1-1 (no meta)
      model cell-1-strip-1-2 (no meta)
      model cell-1-strip-1-3 (no meta)
      model cell-1-inset-1-plot-background (no meta)
      model cell-1-inset-1-panel-1-1 cell=cell-1:inset-1 cartesian=TRUE
        x: continuous identity aes=x data=[8.72143, 35.5786] grid=TRUE/TRUE
        y: continuous identity aes=y data=[0, 8] grid=TRUE/TRUE
      model cell-2-plot-background (no meta)
      model cell-2-panel-1-1 cell=cell-2 cartesian=TRUE
        x: continuous identity aes=x data=[-82.0778, -75.7732] grid=TRUE/FALSE
        y: continuous identity aes=y data=[35.8155, 36.5896] grid=TRUE/FALSE
      model cell-2-panel-1-2 cell=cell-2 cartesian=TRUE
        x: continuous identity aes=x data=[-82.0778, -75.7732] grid=TRUE/FALSE
        y: continuous identity aes=y data=[35.8155, 36.5896] grid=TRUE/FALSE
      model cell-2-panel-2-1 cell=cell-2 cartesian=TRUE
        x: continuous identity aes=x data=[-82.0778, -75.7732] grid=TRUE/FALSE
        y: continuous identity aes=y data=[35.8155, 36.5896] grid=TRUE/FALSE
      model cell-2-axis-y-2 (no meta)
      model cell-2-axis-y-5 (no meta)
      model cell-2-strip-1-1 (no meta)
      model cell-2-strip-1-2 (no meta)
      model cell-2-strip-2-1 (no meta)
      meta cell-1:p1-1:l1: legend=8 cond=8 join=8
      meta cell-1:p1-2:l1: legend=8 cond=8 join=8
      meta cell-1:p1-3:l1: legend=8 cond=8 join=8
      meta cell-2:p1-1:l1: legend=8 cond=8 join=8
      meta cell-2:p1-2:l1: legend=8 cond=8 join=8
      meta cell-2:p2-1:l1: legend=8 cond=8 join=8
      cond: cell-1:pick:fill, cell-2:pick:fill
      lint scales: cell-1-inset-1 none; cell-1 fill(3); cell-2 fill(3)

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
      legend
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
      pan: cell-1-inset-1-panel-1-1
      text legend: cyl_f | 4 | 6 | 8
      text cell-1-panel-1-1: 2 | 3 | 4 | 5 | 15 | 30
      text <root>: A | B
      key cell-1:p1-1:l1 (32)
      key cell-2:p1-1:l1 (32)
      key legend:color (3)
      model legend (no meta)
      model cell-1-plot-background (no meta)
      model cell-1-panel-1-1 (no meta)
      model cell-1-inset-1-plot-background (no meta)
      model cell-1-inset-1-panel-1-1 cell=cell-1:inset-1 cartesian=TRUE
        x: continuous identity aes=x data=[8.72143, 35.5786] grid=TRUE/TRUE
        y: continuous identity aes=y data=[0, 8] grid=TRUE/TRUE
      model cell-2-plot-background (no meta)
      model cell-2-panel-1-1 (no meta)
      meta cell-1:p1-1:l1: tooltip=32 legend=32 join=32
      meta cell-2:p1-1:l1: tooltip=32 legend=32 join=32
      meta legend:color: legend_for=3 tooltip=3
      lint scales: cell-1-inset-1 none; cell-1 color(3); cell-2 color(3)
      lint legends: legend(3)

# case 10: container=indep facet=wrap legend=bottom sec=both coord=cartesian marginal=none inset=none xlab=long page=normal titles=titles interact=keys anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=indep facet=wrap legend=bottom sec=both coord=cartesian marginal=none inset=none xlab=long page=normal titles=titles interact=keys anim=none
      cell-1-panel-1-1 {layer-1-point-g1}
      cell-1-panel-1-2 {layer-1-point-g2}
      cell-1-panel-1-3 {layer-1-point-g3}
      cell-1-axis-y-9
      cell-1-axis-x-3
      cell-1-axis-x-5
      cell-1-axis-x-7
      cell-1-axis-y2-9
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
      cell-2-panel-1-1 {layer-1-point-g4}
      cell-2-axis-y-9
      cell-2-axis-x-14
      cell-2-axis-y2-9
      cell-2-axis-x2-14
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
      model cell-1-panel-1-1 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
      model cell-1-panel-1-2 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
      model cell-1-panel-1-3 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
      model cell-1-axis-y-9 (no meta)
      model cell-1-axis-x-3 (no meta)
      model cell-1-axis-x-5 (no meta)
      model cell-1-axis-x-7 (no meta)
      model cell-1-axis-y2-9 (no meta)
      model cell-1-axis-x2-3 (no meta)
      model cell-1-axis-x2-5 (no meta)
      model cell-1-axis-x2-7 (no meta)
      model cell-1-strip-1-1 (no meta)
      model cell-1-strip-1-2 (no meta)
      model cell-1-strip-1-3 (no meta)
      model cell-1-legend (no meta)
      model cell-2-panel-1-1 cell=cell-2 cartesian=TRUE
        x: continuous identity aes=x data=[52, 335] grid=TRUE/TRUE
        y: continuous identity aes=y data=[14.5, 22.9] grid=TRUE/TRUE
      model cell-2-axis-y-9 (no meta)
      model cell-2-axis-x-14 (no meta)
      model cell-2-axis-y2-9 (no meta)
      model cell-2-axis-x2-14 (no meta)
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
      text <root>: A | B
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
      comp-1-legend
      cell-1-plot
        cell-1-plot-background
        cell-1-panel-area
          cell-1-panel-1-1 {layer-1-sf-g1, layer-1-sf-g2, layer-1-sf-g3, layer-1-sf-g4, layer-1-sf-g5, layer-1-sf-g6, layer-1-sf-g7, layer-1-sf-g8, layer-1-sf-g9, layer-1-sf-g10, layer-1-sf-g11, layer-1-sf-g12, layer-1-sf-g13, layer-1-sf-g14, layer-1-sf-g15, layer-1-sf-g16, layer-1-sf-g17, layer-1-sf-g18, layer-1-sf-g19, layer-1-sf-g20, layer-1-sf-g21, layer-1-sf-g22, layer-1-sf-g23, layer-1-sf-g24}
          cell-1-axis-y-1
          cell-1-axis-x-3
      cell-2-plot
        cell-2-plot-background
        cell-2-panel-area
          cell-2-panel-1-1 {layer-1-sf-g25, layer-1-sf-g26, layer-1-sf-g27, layer-1-sf-g28, layer-1-sf-g29, layer-1-sf-g30, layer-1-sf-g31, layer-1-sf-g32, layer-1-sf-g33, layer-1-sf-g34, layer-1-sf-g35, layer-1-sf-g36, layer-1-sf-g37, layer-1-sf-g38, layer-1-sf-g39, layer-1-sf-g40, layer-1-sf-g41, layer-1-sf-g42, layer-1-sf-g43, layer-1-sf-g44, layer-1-sf-g45, layer-1-sf-g46, layer-1-sf-g47, layer-1-sf-g48}
          cell-2-axis-y-1
          cell-2-axis-x-3
      comp-2-legend
      cell-3-plot
        cell-3-plot-background
        cell-3-panel-area
          cell-3-panel-1-1 {layer-1-sf-g49, layer-1-sf-g50, layer-1-sf-g51, layer-1-sf-g52, layer-1-sf-g53, layer-1-sf-g54, layer-1-sf-g55, layer-1-sf-g56, layer-1-sf-g57, layer-1-sf-g58, layer-1-sf-g59, layer-1-sf-g60, layer-1-sf-g61, layer-1-sf-g62, layer-1-sf-g63, layer-1-sf-g64, layer-1-sf-g65, layer-1-sf-g66, layer-1-sf-g67, layer-1-sf-g68, layer-1-sf-g69, layer-1-sf-g70, layer-1-sf-g71, layer-1-sf-g72}
          cell-3-axis-y-1
          cell-3-axis-x-3
      cell-4-plot
        cell-4-plot-background
        cell-4-panel-area
          cell-4-panel-1-1 {layer-1-sf-g73, layer-1-sf-g74, layer-1-sf-g75, layer-1-sf-g76, layer-1-sf-g77, layer-1-sf-g78, layer-1-sf-g79, layer-1-sf-g80, layer-1-sf-g81, layer-1-sf-g82, layer-1-sf-g83, layer-1-sf-g84, layer-1-sf-g85, layer-1-sf-g86, layer-1-sf-g87, layer-1-sf-g88, layer-1-sf-g89, layer-1-sf-g90, layer-1-sf-g91, layer-1-sf-g92, layer-1-sf-g93, layer-1-sf-g94, layer-1-sf-g95, layer-1-sf-g96}
          cell-4-axis-y-1
          cell-4-axis-x-3
      pan: cell-1-panel-1-1, cell-2-panel-1-1, cell-3-panel-1-1, cell-4-panel-1-1
      text comp-1-legend: grp | a | b | c
      text cell-1-panel-1-1: 82°W | 81°W | 80°W | 79°W | 78°W | 77°W | 76°W | 35.8°N | 36°N | 36.2°N | 36.4°N | 36.6°N
      text cell-2-panel-1-1: 82°W | 81°W | 80°W | 79°W | 78°W | 77°W | 76°W | 35.8°N | 36°N | 36.2°N | 36.4°N | 36.6°N
      text comp-2-legend: grp | a | b | c
      text cell-3-panel-1-1: 82°W | 81°W | 80°W | 79°W | 78°W | 77°W | 76°W | 35.8°N | 36°N | 36.2°N | 36.4°N | 36.6°N
      text cell-4-panel-1-1: 82°W | 81°W | 80°W | 79°W | 78°W | 77°W | 76°W | 35.8°N | 36°N | 36.2°N | 36.4°N | 36.6°N
      key cell-1:p1-1:l1 (24)
      key cell-2:p1-1:l1 (24)
      key cell-3:p1-1:l1 (24)
      key cell-4:p1-1:l1 (24)
      key legend:fill (6)
      model comp-1-legend (no meta)
      model cell-1-plot-background (no meta)
      model cell-1-panel-1-1 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=x data=[-82.0778, -75.7732] grid=TRUE/FALSE
        y: continuous identity aes=y data=[35.8155, 36.5896] grid=TRUE/FALSE
      model cell-1-axis-y-1 (no meta)
      model cell-1-axis-x-3 (no meta)
      model cell-2-plot-background (no meta)
      model cell-2-panel-1-1 cell=cell-2 cartesian=TRUE
        x: continuous identity aes=x data=[-82.0778, -75.7732] grid=TRUE/FALSE
        y: continuous identity aes=y data=[35.8155, 36.5896] grid=TRUE/FALSE
      model cell-2-axis-y-1 (no meta)
      model cell-2-axis-x-3 (no meta)
      model comp-2-legend (no meta)
      model cell-3-plot-background (no meta)
      model cell-3-panel-1-1 cell=cell-3 cartesian=TRUE
        x: continuous identity aes=x data=[-82.0778, -75.7732] grid=TRUE/FALSE
        y: continuous identity aes=y data=[35.8155, 36.5896] grid=TRUE/FALSE
      model cell-3-axis-y-1 (no meta)
      model cell-3-axis-x-3 (no meta)
      model cell-4-plot-background (no meta)
      model cell-4-panel-1-1 cell=cell-4 cartesian=TRUE
        x: continuous identity aes=x data=[-82.0778, -75.7732] grid=TRUE/FALSE
        y: continuous identity aes=y data=[35.8155, 36.5896] grid=TRUE/FALSE
      model cell-4-axis-y-1 (no meta)
      model cell-4-axis-x-3 (no meta)
      meta cell-1:p1-1:l1: tooltip=24 legend=24 join=24
      meta cell-2:p1-1:l1: tooltip=24 legend=24 join=24
      meta cell-3:p1-1:l1: tooltip=24 legend=24 join=24
      meta cell-4:p1-1:l1: tooltip=24 legend=24 join=24
      meta legend:fill: legend_for=6 tooltip=6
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
          cell-1-axis-x-4
          cell-1-axis-x-6
          cell-1-axis-x-8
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
      cell-2-panel-1-1 {layer-1-point-g5}
      cell-2-axis-y-12
      cell-2-axis-x-3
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
      model cell-1-axis-x-4 (no meta)
      model cell-1-axis-x-6 (no meta)
      model cell-1-axis-x-8 (no meta)
      model cell-1-strip-1-1 (no meta)
      model cell-1-strip-1-2 (no meta)
      model cell-1-strip-1-3 (no meta)
      model cell-1-legend (no meta)
      model cell-1-inset-1-plot-background (no meta)
      model cell-1-inset-1-panel-1-1 cell=cell-1:inset-1 cartesian=TRUE
        x: continuous identity aes=x data=[8.72143, 35.5786] grid=TRUE/TRUE
        y: continuous identity aes=y data=[0, 8] grid=TRUE/TRUE
      model cell-2-panel-1-1 cell=cell-2 cartesian=TRUE
        x: continuous identity aes=y data=[14.5, 22.9] grid=TRUE/TRUE
        y: continuous identity aes=x data=[52, 335] grid=TRUE/TRUE
      model cell-2-axis-y-12 (no meta)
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
      warning: Not enough room for the panels: left out the cell secondary x axes, cell x-axis titles, cell x tick labels (with their ticks), cell legends, inset title, inset x-axis title, inset x tick labels (with their ticks), inset y-axis title, and inset y tick labels (with their ticks).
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
      cell-2-panel-1-1 {layer-1-point-g6}
      cell-2-axis-y-12
      cell-2-axis-y2-12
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
      pan: cell-1-panel-1-1, cell-1-panel-1-2, cell-1-panel-1-3, cell-1-panel-2-1, cell-1-panel-2-2, cell-1-panel-2-3, cell-1-inset-1-panel-1-1, cell-2-panel-1-1, cell-3-panel-1-1, cell-4-panel-1-1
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
      text <root>: A | B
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
      model cell-2-panel-1-1 cell=cell-2 cartesian=TRUE
        x: continuous identity aes=x data=[52, 335] grid=TRUE/TRUE
        y: continuous identity aes=y data=[14.5, 22.9] grid=TRUE/TRUE
      model cell-2-axis-y-12 (no meta)
      model cell-2-axis-y2-12 (no meta)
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
          axis-y-1
          axis-x-3
          axis-title-y
          axis-title-x
      pan: panel-1-1, mark-1-panel-1-1
      text mark-1-panel-1-1: 82°W | 81°W | 80°W | 79°W | 78°W | 77°W | 76°W | 35.8°N | 36°N | 36.2°N | 36.4°N | 36.6°N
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
        x: continuous identity aes=x data=[-82.0778, -75.7732] grid=TRUE/FALSE
        y: continuous identity aes=y data=[35.8155, 36.5896] grid=TRUE/FALSE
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
      warning: Not enough room for the panels: left out the cell y-axis titles, cell y tick labels (with their ticks), inset title, inset x-axis title, inset y-axis title, and inset y tick labels (with their ticks).
      ! The panels still have almost no room.
      i Make the plot (or its composition cell) wider, or the inset larger, to keep them.
      cell-2-plot
        cell-2-plot-background
        cell-2-panel-area
          cell-2-panel-1-1 {layer-1-point-g1}
          cell-2-panel-1-2 {layer-1-point-g2}
          cell-2-panel-2-1 {layer-1-point-g3}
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
          cell-2-legend
      cell-1-panel-1-1 {layer-1-point-g4}
      cell-1-axis-x-3
      cell-1-axis-x2-3
      cell-1-axis-title-x
      cell-1-axis-title-x2
      cell-1-legend
      cell-1-inset-1
        cell-1-inset-1-plot
          cell-1-inset-1-plot-background
          cell-1-inset-1-panel-area
            cell-1-inset-1-panel-1-1 {layer-1-bar-g5}
            cell-1-inset-1-axis-x-3
      pan: cell-2-panel-1-1, cell-2-panel-1-2, cell-2-panel-2-1, cell-1-panel-1-1, cell-1-inset-1-panel-1-1
      text cell-2-strip-1-1: 3
      text cell-2-strip-1-2: 4
      text cell-2-strip-2-1: 5
      text cell-2-axis-title-x: hp
      text cell-2-axis-title-x2: twice
      text cell-2-legend: cyl_f | 4 | 6 | 8
      text cell-1-axis-title-x: wt
      text cell-1-axis-title-x2: twice
      text cell-1-legend: cyl_f | 4 | 6 | 8
      text <root>: A | B
      key cell-1:p1-1:l1 (32)
      key cell-2:p1-1:l1 (15)
      key cell-2:p1-2:l1 (12)
      key cell-2:p2-1:l1 (5)
      key legend:color (6)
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
      model cell-2-legend (no meta)
      model cell-1-panel-1-1 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
      model cell-1-axis-x-3 (no meta)
      model cell-1-axis-x2-3 (no meta)
      model cell-1-legend (no meta)
      model cell-1-inset-1-plot-background (no meta)
      model cell-1-inset-1-panel-1-1 cell=cell-1:inset-1 cartesian=TRUE
        x: continuous identity aes=x data=[8.72143, 35.5786] grid=TRUE/TRUE
        y: continuous identity aes=y data=[0, 8] grid=TRUE/TRUE
      model cell-1-inset-1-axis-x-3 (no meta)
      meta cell-1:p1-1:l1: tooltip=32 legend=32 join=32
      meta cell-2:p1-1:l1: tooltip=15 legend=15 join=15
      meta cell-2:p1-2:l1: tooltip=12 legend=12 join=12
      meta cell-2:p2-1:l1: tooltip=5 legend=5 join=5
      meta legend:color: tooltip=6 legend_for=6
      lint scales: cell-2 color(3); cell-1 color(3); cell-1-inset-1 none

# case 29: container=fallback facet=wrap legend=collect sec=none coord=fixed marginal=none inset=plot xlab=short page=mid titles=tags interact=none anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=fallback facet=wrap legend=collect sec=none coord=fixed marginal=none inset=plot xlab=short page=mid titles=tags interact=none anim=none
      warning: Not enough room for the panels: left out the cell x-axis titles, cell x tick labels (with their ticks), cell y-axis titles, cell y tick labels (with their ticks), inset title, inset x-axis title, inset x tick labels (with their ticks), inset y-axis title, and inset y tick labels (with their ticks).
      ! The panels still have almost no room.
      i Make the plot (or its composition cell) larger, or the inset larger, to keep them.
      legend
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
      pan: cell-1-panel-1-1, cell-1-panel-1-2, cell-1-panel-1-3, cell-1-inset-1-panel-1-1, cell-2-panel-1-1, cell-2-panel-1-2, cell-2-panel-2-1
      text legend: cyl_f | 4 | 6 | 8
      text cell-1-strip-1-1: 3
      text cell-1-strip-1-2: 4
      text cell-1-strip-1-3: 5
      text cell-1-axis-title-y: mpg
      text cell-2-strip-1-1: 3
      text cell-2-strip-1-2: 4
      text cell-2-strip-2-1: 5
      text <root>: A | B
      model legend (no meta)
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
      lint scales: cell-1-inset-1 none; cell-1 color(3); cell-2 color(3)
      lint legends: legend(3)

# case 30: container=indep facet=none legend=right sec=y coord=sf marginal=none inset=plot xlab=short page=narrow titles=none interact=none anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=indep facet=none legend=right sec=y coord=sf marginal=none inset=plot xlab=short page=narrow titles=none interact=none anim=none
      note: secondary axes left out: a map rejects them (VP-259)
      warning: Not enough room for the panels: left out the cell y tick labels (with their ticks), cell legends, inset title, inset x-axis title, inset x tick labels (with their ticks), inset y-axis title, and inset y tick labels (with their ticks).
      ! The panels still have almost no room.
      i Make the plot (or its composition cell) wider, or the inset larger, to keep them.
      cell-1-plot
        cell-1-plot-background
        cell-1-panel-area
          cell-1-panel-1-1 {layer-1-sf-g1, layer-1-sf-g2, layer-1-sf-g3}
          cell-1-axis-x-3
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
      pan: cell-1-panel-1-1, cell-1-inset-1-panel-1-1, cell-2-panel-1-1
      text cell-1-panel-1-1: 82°W | 81°W | 80°W | 79°W | 78°W | 77°W | 76°W | 35.8°N | 36°N | 36.2°N | 36.4°N | 36.6°N
      text cell-2-panel-1-1: 82°W | 81°W | 80°W | 79°W | 78°W | 77°W | 76°W | 35.8°N | 36°N | 36.2°N | 36.4°N | 36.6°N
      model cell-1-plot-background (no meta)
      model cell-1-panel-1-1 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=x data=[-82.0778, -75.7732] grid=TRUE/FALSE
        y: continuous identity aes=y data=[35.8155, 36.5896] grid=TRUE/FALSE
      model cell-1-axis-x-3 (no meta)
      model cell-1-inset-1-plot-background (no meta)
      model cell-1-inset-1-panel-1-1 cell=cell-1:inset-1 cartesian=TRUE
        x: continuous identity aes=x data=[8.72143, 35.5786] grid=TRUE/TRUE
        y: continuous identity aes=y data=[0, 8] grid=TRUE/TRUE
      model cell-2-plot-background (no meta)
      model cell-2-panel-1-1 cell=cell-2 cartesian=TRUE
        x: continuous identity aes=x data=[-82.0778, -75.7732] grid=TRUE/FALSE
        y: continuous identity aes=y data=[35.8155, 36.5896] grid=TRUE/FALSE
      model cell-2-axis-x-3 (no meta)
      lint scales: cell-1-inset-1 none; cell-1 fill(3); cell-2 fill(3)

# case 31: container=indep facet=none legend=inside sec=none coord=flip marginal=none inset=panel xlab=short page=mid titles=none interact=selection anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=indep facet=none legend=inside sec=none coord=flip marginal=none inset=panel xlab=short page=mid titles=none interact=selection anim=none
      warning: Not enough height for the panels: left out the inset title, inset x-axis title, inset x tick labels (with their ticks), and inset y-axis title.
      ! The panels still have almost no room.
      i Make the inset taller to keep them.
      cell-1-panel-1-1 {layer-1-point-g1}
      cell-1-axis-y-4
      cell-1-axis-x-3
      cell-1-axis-title-y
      cell-1-axis-title-x
      cell-1-legend-inside-anchor
        cell-1-legend
      cell-2-panel-1-1 {layer-1-point-g2}
      cell-2-axis-y-4
      cell-2-axis-x-8
      cell-2-axis-title-y
      cell-2-axis-title-x
      cell-2-legend-inside-anchor
        cell-2-legend
      cell-1-inset-1
        cell-1-inset-1-plot
          cell-1-inset-1-plot-background
          cell-1-inset-1-panel-area
            cell-1-inset-1-panel-1-1 {layer-1-bar-g3}
            cell-1-inset-1-axis-y-1
      pan: cell-1-panel-1-1, cell-2-panel-1-1, cell-1-inset-1-panel-1-1
      text cell-1-axis-title-y: wt
      text cell-1-axis-title-x: mpg
      text cell-1-legend: cyl_f | 4 | 6 | 8
      text cell-2-axis-title-y: hp
      text cell-2-axis-title-x: qsec
      text cell-2-legend: cyl_f | 4 | 6 | 8
      key cell-1:p1-1:l1 (32)
      key cell-2:p1-1:l1 (32)
      key legend:color (6)
      model cell-1-panel-1-1 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
        y: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
      model cell-1-axis-y-4 (no meta)
      model cell-1-axis-x-3 (no meta)
      model cell-1-legend (no meta)
      model cell-2-panel-1-1 cell=cell-2 cartesian=TRUE
        x: continuous identity aes=y data=[14.5, 22.9] grid=TRUE/TRUE
        y: continuous identity aes=x data=[52, 335] grid=TRUE/TRUE
      model cell-2-axis-y-4 (no meta)
      model cell-2-axis-x-8 (no meta)
      model cell-2-legend (no meta)
      model cell-1-inset-1-plot-background (no meta)
      model cell-1-inset-1-panel-1-1 cell=cell-1:inset-1 cartesian=TRUE
        x: continuous identity aes=x data=[8.72143, 35.5786] grid=TRUE/TRUE
        y: continuous identity aes=y data=[0, 8] grid=TRUE/TRUE
      model cell-1-inset-1-axis-y-1 (no meta)
      meta cell-1:p1-1:l1: legend=32 cond=32 join=32
      meta cell-2:p1-1:l1: legend=32 cond=32 join=32
      meta legend:color: legend_for=6 tooltip=6
      cond: cell-1:pick:color, cell-2:pick:color
      lint scales: cell-1 color(3); cell-2 color(3); cell-1-inset-1 none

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
          cell-1-axis-y-2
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
      model cell-1-axis-y-2 (no meta)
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

# case 33: container=nested facet=none legend=right sec=y coord=cartesian marginal=none inset=plot xlab=short page=normal titles=none interact=keys anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=nested facet=none legend=right sec=y coord=cartesian marginal=none inset=plot xlab=short page=normal titles=none interact=keys anim=none
      warning: Not enough height for the panels: left out the inset title and inset x-axis title.
      i Make the inset taller to keep them.
      cell-1-panel-1-1 {layer-1-point-g1}
      cell-1-axis-y-4
      cell-1-axis-x-3
      cell-1-axis-y2-4
      cell-1-axis-title-y
      cell-1-axis-title-x
      cell-1-axis-title-y2
      cell-1-legend
      cell-2-panel-1-1 {layer-1-point-g2}
      cell-2-axis-y-12
      cell-2-axis-x-3
      cell-2-axis-y2-12
      cell-2-axis-title-y
      cell-2-axis-title-x
      cell-2-axis-title-y2
      cell-2-legend
      cell-1-inset-1
        cell-1-inset-1-plot
          cell-1-inset-1-plot-background
          cell-1-inset-1-panel-area
            cell-1-inset-1-panel-1-1 {layer-1-bar-g3}
            cell-1-inset-1-axis-y-1
            cell-1-inset-1-axis-x-3
            cell-1-inset-1-axis-title-y
      cell-3-panel-1-1 {layer-1-point-g4}
      cell-3-axis-y-4
      cell-3-axis-x-3
      cell-3-axis-y2-4
      cell-3-axis-title-y
      cell-3-axis-title-x
      cell-3-axis-title-y2
      cell-3-legend
      cell-4-panel-1-1 {layer-1-point-g5}
      cell-4-axis-y-12
      cell-4-axis-x-3
      cell-4-axis-y2-12
      cell-4-axis-title-y
      cell-4-axis-title-x
      cell-4-axis-title-y2
      cell-4-legend
      pan: cell-1-panel-1-1, cell-2-panel-1-1, cell-1-inset-1-panel-1-1, cell-3-panel-1-1, cell-4-panel-1-1
      text cell-1-axis-title-y: mpg
      text cell-1-axis-title-x: wt
      text cell-1-axis-title-y2: mpg
      text cell-1-legend: cyl_f | 4 | 6 | 8
      text cell-2-axis-title-y: qsec
      text cell-2-axis-title-x: hp
      text cell-2-axis-title-y2: qsec
      text cell-2-legend: cyl_f | 4 | 6 | 8
      text cell-1-inset-1-axis-title-y: count
      text cell-3-axis-title-y: drat
      text cell-3-axis-title-x: disp
      text cell-3-axis-title-y2: drat
      text cell-3-legend: cyl_f | 4 | 6 | 8
      text cell-4-axis-title-y: hp
      text cell-4-axis-title-x: qsec
      text cell-4-axis-title-y2: hp
      text cell-4-legend: cyl_f | 4 | 6 | 8
      key cell-1 (32)
      key cell-2 (32)
      key cell-3 (32)
      key cell-4 (32)
      key legend:color (12)
      model cell-1-panel-1-1 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
      model cell-1-axis-y-4 (no meta)
      model cell-1-axis-x-3 (no meta)
      model cell-1-axis-y2-4 (no meta)
      model cell-1-legend (no meta)
      model cell-2-panel-1-1 cell=cell-2 cartesian=TRUE
        x: continuous identity aes=x data=[52, 335] grid=TRUE/TRUE
        y: continuous identity aes=y data=[14.5, 22.9] grid=TRUE/TRUE
      model cell-2-axis-y-12 (no meta)
      model cell-2-axis-x-3 (no meta)
      model cell-2-axis-y2-12 (no meta)
      model cell-2-legend (no meta)
      model cell-1-inset-1-plot-background (no meta)
      model cell-1-inset-1-panel-1-1 cell=cell-1:inset-1 cartesian=TRUE
        x: continuous identity aes=x data=[8.72143, 35.5786] grid=TRUE/TRUE
        y: continuous identity aes=y data=[0, 8] grid=TRUE/TRUE
      model cell-1-inset-1-axis-y-1 (no meta)
      model cell-1-inset-1-axis-x-3 (no meta)
      model cell-3-panel-1-1 cell=cell-3 cartesian=TRUE
        x: continuous identity aes=x data=[71.1, 472] grid=TRUE/TRUE
        y: continuous identity aes=y data=[2.76, 4.93] grid=TRUE/TRUE
      model cell-3-axis-y-4 (no meta)
      model cell-3-axis-x-3 (no meta)
      model cell-3-axis-y2-4 (no meta)
      model cell-3-legend (no meta)
      model cell-4-panel-1-1 cell=cell-4 cartesian=TRUE
        x: continuous identity aes=x data=[14.5, 22.9] grid=TRUE/TRUE
        y: continuous identity aes=y data=[52, 335] grid=TRUE/TRUE
      model cell-4-axis-y-12 (no meta)
      model cell-4-axis-x-3 (no meta)
      model cell-4-axis-y2-12 (no meta)
      model cell-4-legend (no meta)
      meta cell-1: legend=32 join=32
      meta cell-2: legend=32 join=32
      meta cell-3: legend=32 join=32
      meta cell-4: legend=32 join=32
      meta legend:color: legend_for=12 tooltip=12
      lint scales: cell-1 color(3); cell-2 color(3); cell-1-inset-1 none; cell-3 color(3); cell-4 color(3)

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
      warning: Not enough room for the panels: left out the cell y-axis titles, cell y tick labels (with their ticks), inset y-axis title, inset y tick labels (with their ticks), inset title, and inset x-axis title.
      ! The panels still have almost no room.
      i Make the plot (or its composition cell) wider, or the inset larger, to keep them.
      cell-2-plot
        cell-2-plot-background
        cell-2-panel-area
          cell-2-panel-1-1 {layer-1-point-g1}
          cell-2-panel-1-2 {layer-1-point-g2}
          cell-2-panel-2-1 {layer-1-point-g3}
          cell-2-axis-x-4
          cell-2-axis-x-6
          cell-2-strip-1-1
          cell-2-strip-1-2
          cell-2-strip-2-1
          cell-2-axis-title-x
          cell-2-legend-inside-anchor
            cell-2-legend
      cell-1-panel-1-1 {layer-1-point-g4}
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
            cell-1-inset-1-panel-1-1 {layer-1-bar-g5}
            cell-1-inset-1-axis-x-3
      pan: cell-2-panel-1-1, cell-2-panel-1-2, cell-2-panel-2-1, cell-1-panel-1-1, cell-1-inset-1-panel-1-1
      text cell-2-strip-1-1: 3
      text cell-2-strip-1-2: 4
      text cell-2-strip-2-1: 5
      text cell-2-axis-title-x: hp
      text cell-2-legend: cyl_f | 4 | 6 | 8
      text cell-1-axis-title-x: wt
      text cell-1-legend: cyl_f | 4 | 6 | 8
      key cell-1:p1-1:l1 (32)
      key cell-2:p1-1:l1 (15)
      key cell-2:p1-2:l1 (12)
      key cell-2:p2-1:l1 (5)
      key legend:color (6)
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
      model cell-2-axis-x-4 (no meta)
      model cell-2-axis-x-6 (no meta)
      model cell-2-strip-1-1 (no meta)
      model cell-2-strip-1-2 (no meta)
      model cell-2-strip-2-1 (no meta)
      model cell-2-legend (no meta)
      model cell-1-panel-1-1 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
      model cell-1-axis-x-3 (no meta)
      model cell-1-legend (no meta)
      model cell-1-inset-1-plot-background (no meta)
      model cell-1-inset-1-panel-1-1 cell=cell-1:inset-1 cartesian=TRUE
        x: continuous identity aes=x data=[8.72143, 35.5786] grid=TRUE/TRUE
        y: continuous identity aes=y data=[0, 8] grid=TRUE/TRUE
      model cell-1-inset-1-axis-x-3 (no meta)
      meta cell-1:p1-1:l1: tooltip=32 legend=32 join=32
      meta cell-2:p1-1:l1: tooltip=15 legend=15 join=15
      meta cell-2:p1-2:l1: tooltip=12 legend=12 join=12
      meta cell-2:p2-1:l1: tooltip=5 legend=5 join=5
      meta legend:color: tooltip=6 legend_for=6
      lint scales: cell-2 color(3); cell-1 color(3); cell-1-inset-1 none

# case 46: container=indep facet=none legend=collect sec=none coord=cartesian marginal=density inset=plot xlab=short page=normal titles=none interact=none anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=indep facet=none legend=collect sec=none coord=cartesian marginal=density inset=plot xlab=short page=normal titles=none interact=none anim=none
      legend
      cell-1-panel-1-1 {layer-1-point-g1}
      cell-1-marginal-top
      cell-1-marginal-right
      cell-1-axis-y-6
      cell-1-axis-x-3
      cell-1-axis-title-y
      cell-1-axis-title-x
      cell-2-panel-1-1 {layer-1-point-g2}
      cell-2-axis-y-6
      cell-2-axis-x-10
      cell-2-axis-title-y
      cell-2-axis-title-x
      cell-1-inset-1
        cell-1-inset-1-plot
          cell-1-inset-1-plot-background
          cell-1-inset-1-panel-area
            cell-1-inset-1-panel-1-1 {layer-1-bar-g3}
            cell-1-inset-1-axis-y-2
            cell-1-inset-1-axis-x-3
            cell-1-inset-1-axis-title-y
            cell-1-inset-1-axis-title-x
      pan: cell-1-panel-1-1, cell-2-panel-1-1, cell-1-inset-1-panel-1-1
      text legend: cyl_f | 4 | 6 | 8
      text cell-1-axis-title-y: mpg
      text cell-1-axis-title-x: wt
      text cell-2-axis-title-y: qsec
      text cell-2-axis-title-x: hp
      text cell-1-inset-1-axis-title-y: count
      text cell-1-inset-1-axis-title-x: mpg
      text cell-1-inset-1-panel-area: Inset
      model legend (no meta)
      model cell-1-panel-1-1 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
      model cell-1-axis-y-6 (no meta)
      model cell-1-axis-x-3 (no meta)
      model cell-2-panel-1-1 cell=cell-2 cartesian=TRUE
        x: continuous identity aes=x data=[52, 335] grid=TRUE/TRUE
        y: continuous identity aes=y data=[14.5, 22.9] grid=TRUE/TRUE
      model cell-2-axis-y-6 (no meta)
      model cell-2-axis-x-10 (no meta)
      model cell-1-inset-1-plot-background (no meta)
      model cell-1-inset-1-panel-1-1 cell=cell-1:inset-1 cartesian=TRUE
        x: continuous identity aes=x data=[8.72143, 35.5786] grid=TRUE/TRUE
        y: continuous identity aes=y data=[0, 8] grid=TRUE/TRUE
      model cell-1-inset-1-axis-y-2 (no meta)
      model cell-1-inset-1-axis-x-3 (no meta)
      lint scales: cell-1 color(3); cell-2 color(3); cell-1-inset-1 none
      lint legends: legend(3)

# case 47: container=nested facet=none legend=nested_collect sec=none coord=cartesian marginal=density inset=panel xlab=long page=normal titles=titles interact=none anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=nested facet=none legend=nested_collect sec=none coord=cartesian marginal=density inset=panel xlab=long page=normal titles=titles interact=none anim=none
      warning: Not enough room for the panels: left out the inset title, inset x-axis title, inset x tick labels (with their ticks), and inset y-axis title.
      ! The panels still have almost no room.
      i Make the inset larger to keep them.
      comp-1-legend
      cell-1-panel-1-1 {layer-1-point-g1}
      cell-1-marginal-top
      cell-1-marginal-right
      cell-1-axis-y-6
      cell-1-axis-x-3
      cell-1-axis-title-y
      cell-1-axis-title-x
      cell-2-panel-1-1 {layer-1-point-g2}
      cell-2-axis-y-14
      cell-2-axis-x-3
      cell-2-axis-title-y
      cell-2-axis-title-x
      cell-1-inset-1
        cell-1-inset-1-plot
          cell-1-inset-1-plot-background
          cell-1-inset-1-panel-area
            cell-1-inset-1-panel-1-1 {layer-1-bar-g3}
            cell-1-inset-1-axis-y-1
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
      pan: cell-1-panel-1-1, cell-2-panel-1-1, cell-1-inset-1-panel-1-1, cell-3-panel-1-1, cell-4-panel-1-1
      text <root>: A title | A subtitle | A caption
      text comp-1-legend: cyl_f | 4 | 6 | 8
      text cell-1-axis-title-y: mpg
      text cell-1-axis-title-x: wt
      text cell-2-axis-title-y: qsec
      text cell-2-axis-title-x: hp
      text comp-3-legend: cyl_f | 4 | 6 | 8
      text cell-3-axis-title-y: drat
      text cell-3-axis-title-x: disp
      text cell-4-axis-title-y: hp
      text cell-4-axis-title-x: qsec
      model comp-1-legend (no meta)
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
      model cell-1-inset-1-plot-background (no meta)
      model cell-1-inset-1-panel-1-1 cell=cell-1:inset-1 cartesian=TRUE
        x: continuous identity aes=x data=[8.72143, 35.5786] grid=TRUE/TRUE
        y: continuous identity aes=y data=[0, 8] grid=TRUE/TRUE
      model cell-1-inset-1-axis-y-1 (no meta)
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
      lint scales: cell-1 color(3); cell-2 color(3); cell-1-inset-1 none; cell-3 color(3); cell-4 color(3)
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
      warning: Not enough room for the panels: left out the cell secondary x axes, cell x-axis titles, cell x tick labels (with their ticks), cell y-axis titles, cell y tick labels (with their ticks), inset title, inset x-axis title, inset x tick labels (with their ticks), inset y-axis title, and inset y tick labels (with their ticks).
      ! The panels still have almost no room.
      i Make the plot (or its composition cell) larger, or the inset larger, to keep them.
      comp-1-legend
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
      cell-2-plot
        cell-2-plot-background
        cell-2-panel-area
          cell-2-panel-1-1 {layer-1-point-g5}
      comp-3-legend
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
      pan: cell-1-panel-1-1, cell-1-panel-1-2, cell-1-panel-1-3, cell-1-inset-1-panel-1-1, cell-2-panel-1-1, cell-3-panel-1-1, cell-4-panel-1-1
      text comp-1-legend: cyl_f | 4 | 6 | 8
      text cell-1-strip-1-1: 3
      text cell-1-strip-1-2: 4
      text cell-1-strip-1-3: 5
      text comp-3-legend: cyl_f | 4 | 6 | 8
      text cell-4-axis-title-y: hp
      text <root>: A | B
      key cell-1 (32)
      key cell-2 (32)
      key cell-3 (32)
      key cell-4 (32)
      key legend:color (6)
      model comp-1-legend (no meta)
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
      model comp-3-legend (no meta)
      model cell-3-plot-background (no meta)
      model cell-3-panel-1-1 cell=cell-3 cartesian=TRUE
        x: continuous identity aes=x data=[71.1, 472] grid=TRUE/TRUE
        y: continuous identity aes=y data=[2.76, 4.93] grid=TRUE/TRUE
      model cell-4-plot-background (no meta)
      model cell-4-panel-1-1 cell=cell-4 cartesian=TRUE
        x: continuous identity aes=x data=[14.5, 22.9] grid=TRUE/TRUE
        y: continuous identity aes=y data=[52, 335] grid=TRUE/TRUE
      model cell-4-axis-y-1 (no meta)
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
      warning: Not enough width for the panels: left out the cell secondary y axes, cell y-axis titles, cell y tick labels (with their ticks), and figure legend.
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
          cell-1-axis-x-4
          cell-1-axis-x-6
          cell-1-axis-x-8
          cell-1-strip-col-1
          cell-1-strip-col-2
          cell-1-strip-col-3
          cell-1-strip-row-1
          cell-1-strip-row-2
          cell-1-axis-title-x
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
      model cell-1-axis-x-4 (no meta)
      model cell-1-axis-x-6 (no meta)
      model cell-1-axis-x-8 (no meta)
      model cell-1-strip-col-1 (no meta)
      model cell-1-strip-col-2 (no meta)
      model cell-1-strip-col-3 (no meta)
      model cell-1-strip-row-1 (no meta)
      model cell-1-strip-row-2 (no meta)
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
      cell-2-plot
        cell-2-plot-background
        cell-2-panel-area
          cell-2-panel-1-1 {layer-1-point-g1}
          cell-2-panel-1-2 {layer-1-point-g2}
          cell-2-panel-2-1 {layer-1-point-g3}
          cell-2-axis-y-2
          cell-2-axis-y-5
          cell-2-strip-1-1
          cell-2-strip-1-2
          cell-2-strip-2-1
          cell-2-axis-title-y
      cell-1-panel-1-1 {layer-1-point-g4}
      cell-1-axis-y-4
      cell-1-axis-x-3
      cell-1-axis-title-y
      cell-1-axis-title-x
      cell-1-legend
      pan: cell-2-panel-1-1, cell-2-panel-1-2, cell-2-panel-2-1, cell-1-panel-1-1
      text cell-2-strip-1-1: 3
      text cell-2-strip-1-2: 4
      text cell-2-strip-2-1: 5
      text cell-2-axis-title-y: qsec
      text cell-1-axis-title-y: mpg
      text cell-1-axis-title-x: wt
      text cell-1-legend: cyl_f | 4 | 6 | 8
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
      model cell-1-panel-1-1 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
      model cell-1-axis-y-4 (no meta)
      model cell-1-axis-x-3 (no meta)
      model cell-1-legend (no meta)
      lint scales: cell-2 color(3); cell-1 color(3)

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

# case 82: container=inset_cell2 facet=none legend=right sec=none coord=cartesian marginal=none inset=none xlab=short page=normal titles=none interact=none anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=inset_cell2 facet=none legend=right sec=none coord=cartesian marginal=none inset=none xlab=short page=normal titles=none interact=none anim=none
      warning: Not enough room for the panels: left out the inset title and inset y-axis title.
      i Make the inset larger to keep them.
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
      cell-2-inset-1
        cell-2-inset-1-plot
          cell-2-inset-1-plot-background
          cell-2-inset-1-panel-area
            cell-2-inset-1-panel-1-1 {layer-1-point-g3}
            cell-2-inset-1-axis-y-1
            cell-2-inset-1-axis-x-3
            cell-2-inset-1-axis-title-x
      pan: cell-1-panel-1-1, cell-2-panel-1-1, cell-2-inset-1-panel-1-1
      text cell-1-axis-title-y: mpg
      text cell-1-axis-title-x: wt
      text cell-1-legend: cyl_f | 4 | 6 | 8
      text cell-2-axis-title-y: qsec
      text cell-2-axis-title-x: hp
      text cell-2-legend: cyl_f | 4 | 6 | 8
      text cell-2-inset-1-axis-title-x: wt
      key cell-2:inset-1 (32)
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
      model cell-2-inset-1-plot-background (no meta)
      model cell-2-inset-1-panel-1-1 cell=cell-2:inset-1 cartesian=TRUE
        x: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
      model cell-2-inset-1-axis-y-1 (no meta)
      model cell-2-inset-1-axis-x-3 (no meta)
      meta cell-2:inset-1: join=32
      lint scales: cell-1 color(3); cell-2 color(3); cell-2-inset-1 none

# case 84: container=inset_shared_cond facet=none legend=right sec=none coord=cartesian marginal=none inset=none xlab=short page=normal titles=none interact=selection anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=inset_shared_cond facet=none legend=right sec=none coord=cartesian marginal=none inset=none xlab=short page=normal titles=none interact=selection anim=none
      warning: Not enough width for the panels: left out the inset y-axis title.
      i Make the inset wider to keep them.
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
      cell-2-inset-1
        cell-2-inset-1-plot
          cell-2-inset-1-plot-background
          cell-2-inset-1-panel-area
            cell-2-inset-1-panel-1-1 {layer-1-point-g3}
            cell-2-inset-1-axis-y-1
            cell-2-inset-1-axis-x-3
            cell-2-inset-1-axis-title-x
            cell-2-inset-1-legend
      pan: cell-1-panel-1-1, cell-2-panel-1-1, cell-2-inset-1-panel-1-1
      text cell-1-axis-title-y: mpg
      text cell-1-axis-title-x: wt
      text cell-1-legend: cyl_f | 4 | 6 | 8
      text cell-2-axis-title-y: qsec
      text cell-2-axis-title-x: hp
      text cell-2-legend: cyl_f | 4 | 6 | 8
      text cell-2-inset-1-axis-title-x: qsec
      text cell-2-inset-1-legend: cyl_f | 4 | 6 | 8
      key cell-1:p1-1:l1 (32)
      key cell-2:inset-1:p1-1:l1 (32)
      key cell-2:p1-1:l1 (32)
      key legend:color (9)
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
      model cell-2-inset-1-plot-background (no meta)
      model cell-2-inset-1-panel-1-1 cell=cell-2:inset-1 cartesian=TRUE
        x: continuous identity aes=x data=[14.5, 22.9] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
      model cell-2-inset-1-axis-y-1 (no meta)
      model cell-2-inset-1-axis-x-3 (no meta)
      model cell-2-inset-1-legend (no meta)
      meta cell-1:p1-1:l1: legend=32 cond=32 join=32
      meta cell-2:inset-1:p1-1:l1: legend=32 cond=32 join=32
      meta cell-2:p1-1:l1: legend=32 cond=32 join=32
      meta legend:color: legend_for=9 tooltip=9
      cond: cell-1:pick:color, cell-2:inset-1:pick:color, cell-2:pick:color
      lint scales: cell-1 color(3); cell-2 color(3); cell-2-inset-1 color(3)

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
      cell-3-axis-y-4
      cell-3-axis-x-4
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
      model cell-3-axis-y-4 (no meta)
      model cell-3-axis-x-4 (no meta)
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

# case 103: container=thin_unbreakable facet=none legend=right sec=none coord=cartesian marginal=none inset=none xlab=short page=h3 titles=none interact=none anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=thin_unbreakable facet=none legend=right sec=none coord=cartesian marginal=none inset=none xlab=short page=h3 titles=none interact=none anim=none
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
        x: discrete identity aes=x levels=[10000000000000000001, 10000000000000000002, 10000000000000000003, 10000000000000000004, 10000000000000000005, 10000000000000000006, 10000000000000000007, 10000000000000000008] data=[1, 8] grid=TRUE/FALSE
        y: continuous identity aes=y data=[0, 8] grid=TRUE/TRUE
      model cell-1-axis-y-4 (no meta)
      model cell-1-axis-x-3 (no meta)
      model cell-2-panel-1-1 cell=cell-2 cartesian=TRUE
        x: discrete identity aes=x levels=[10000000000000000001, 10000000000000000002, 10000000000000000003, 10000000000000000004, 10000000000000000005, 10000000000000000006, 10000000000000000007, 10000000000000000008] data=[1, 8] grid=TRUE/FALSE
        y: continuous identity aes=y data=[0, 8] grid=TRUE/TRUE
      model cell-2-axis-y-4 (no meta)
      model cell-2-axis-x-8 (no meta)
      model cell-3-panel-1-1 cell=cell-3 cartesian=TRUE
        x: discrete identity aes=x levels=[10000000000000000001, 10000000000000000002, 10000000000000000003, 10000000000000000004, 10000000000000000005, 10000000000000000006, 10000000000000000007, 10000000000000000008] data=[1, 8] grid=TRUE/FALSE
        y: continuous identity aes=y data=[0, 8] grid=TRUE/TRUE
      model cell-3-axis-y-4 (no meta)
      model cell-3-axis-x-13 (no meta)
      lint scales: cell-1 none; cell-2 none; cell-3 none

# case 105: container=polar_collect facet=none legend=right sec=none coord=cartesian marginal=none inset=none xlab=short page=8x0.9 titles=none interact=none anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=polar_collect facet=none legend=right sec=none coord=cartesian marginal=none inset=none xlab=short page=8x0.9 titles=none interact=none anim=none
      legend
      cell-1-plot
        cell-1-plot-background
        cell-1-panel-area
          cell-1-panel-1-1 {layer-1-point-g1}
      cell-2-plot
        cell-2-plot-background
        cell-2-panel-area
          cell-2-panel-1-1 {layer-1-point-g2}
      text legend: cyl_f | 4 | 6 | 8
      text cell-1-panel-1-1: 2 | 3 | 4 | 5 | 15 | 30
      text cell-2-panel-1-1: 2 | 3 | 4 | 5 | 15 | 30
      model legend (no meta)
      model cell-1-plot-background (no meta)
      model cell-1-panel-1-1 (no meta)
      model cell-2-plot-background (no meta)
      model cell-2-panel-1-1 (no meta)
      lint scales: cell-1 color(3); cell-2 color(3)
      lint legends: legend(3)

# case 110: container=span facet=none legend=right sec=none coord=cartesian marginal=none inset=none xlab=short page=h2.2 titles=none interact=none anim=none span=ab_cc

    Code
      cat(lines, sep = "\n")
    Output
      container=span facet=none legend=right sec=none coord=cartesian marginal=none inset=none xlab=short page=h2.2 titles=none interact=none anim=none span=ab_cc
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
      cell-3-panel-1-1 {layer-1-point-g3}
      cell-3-axis-y-4
      cell-3-axis-x-4
      cell-3-axis-title-y
      cell-3-axis-title-x
      cell-3-legend
      pan: cell-1-panel-1-1, cell-2-panel-1-1, cell-3-panel-1-1
      text cell-1-axis-title-y: qsec
      text cell-1-axis-title-x: hp
      text cell-2-axis-title-y: drat
      text cell-2-axis-title-x: disp
      text cell-3-axis-title-y: mpg
      text cell-3-axis-title-x: wt
      text <root>: A caption
      text cell-3-legend: cyl_f | 4 | 6 | 8
      model cell-1-panel-1-1 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=x data=[52, 335] grid=TRUE/TRUE
        y: continuous identity aes=y data=[14.5, 22.9] grid=TRUE/TRUE
      model cell-1-axis-y-4 (no meta)
      model cell-1-axis-x-3 (no meta)
      model cell-2-panel-1-1 cell=cell-2 cartesian=TRUE
        x: continuous identity aes=x data=[71.1, 472] grid=TRUE/TRUE
        y: continuous identity aes=y data=[2.76, 4.93] grid=TRUE/TRUE
      model cell-2-axis-y-4 (no meta)
      model cell-2-axis-x-8 (no meta)
      model cell-3-panel-1-1 cell=cell-3 cartesian=TRUE
        x: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
      model cell-3-axis-y-4 (no meta)
      model cell-3-axis-x-4 (no meta)
      model cell-3-legend (no meta)
      lint scales: cell-1 color(3); cell-2 color(3); cell-3 color(3)

# case 111: container=span facet=none legend=right sec=none coord=cartesian marginal=none inset=none xlab=short page=h2.2 titles=none interact=none anim=none span=ab_ac

    Code
      cat(lines, sep = "\n")
    Output
      container=span facet=none legend=right sec=none coord=cartesian marginal=none inset=none xlab=short page=h2.2 titles=none interact=none anim=none span=ab_ac
      cell-1-panel-1-1 {layer-1-point-g1}
      cell-1-axis-y-2
      cell-1-axis-x-3
      cell-1-axis-title-y
      cell-1-axis-title-x
      cell-1-legend
      cell-2-panel-1-1 {layer-1-point-g2}
      cell-2-axis-y-4
      cell-2-axis-x-8
      cell-2-axis-title-y
      cell-2-axis-title-x
      cell-3-panel-1-1 {layer-1-point-g3}
      cell-3-axis-y-12
      cell-3-axis-x-8
      cell-3-axis-title-y
      cell-3-axis-title-x
      pan: cell-1-panel-1-1, cell-2-panel-1-1, cell-3-panel-1-1
      text cell-1-axis-title-y: mpg
      text cell-1-axis-title-x: wt
      text <root>: A caption
      text cell-1-legend: cyl_f | 4 | 6 | 8
      text cell-2-axis-title-y: qsec
      text cell-2-axis-title-x: hp
      text cell-3-axis-title-y: drat
      text cell-3-axis-title-x: disp
      model cell-1-panel-1-1 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
      model cell-1-axis-y-2 (no meta)
      model cell-1-axis-x-3 (no meta)
      model cell-1-legend (no meta)
      model cell-2-panel-1-1 cell=cell-2 cartesian=TRUE
        x: continuous identity aes=x data=[52, 335] grid=TRUE/TRUE
        y: continuous identity aes=y data=[14.5, 22.9] grid=TRUE/TRUE
      model cell-2-axis-y-4 (no meta)
      model cell-2-axis-x-8 (no meta)
      model cell-3-panel-1-1 cell=cell-3 cartesian=TRUE
        x: continuous identity aes=x data=[71.1, 472] grid=TRUE/TRUE
        y: continuous identity aes=y data=[2.76, 4.93] grid=TRUE/TRUE
      model cell-3-axis-y-12 (no meta)
      model cell-3-axis-x-8 (no meta)
      lint scales: cell-1 color(3); cell-2 color(3); cell-3 color(3)

# case 114: container=free_side facet=none legend=right sec=none coord=cartesian marginal=none inset=none xlab=short page=h2.2 titles=none interact=none anim=none side=l_label_b

    Code
      cat(lines, sep = "\n")
    Output
      container=free_side facet=none legend=right sec=none coord=cartesian marginal=none inset=none xlab=short page=h2.2 titles=none interact=none anim=none side=l_label_b
      cell-1-panel-1-1 {layer-1-point-g1}
      cell-1-axis-y-4
      cell-1-axis-x-3
      cell-1-axis-title-y
      cell-1-axis-title-x
      cell-2-panel-1-1 {layer-1-point-g2}
      cell-2-axis-y-4
      cell-2-axis-x-4
      cell-2-axis-title-y
      cell-2-axis-title-x
      cell-2-legend
      pan: cell-1-panel-1-1, cell-2-panel-1-1
      text cell-1-axis-title-y: mpg
      text cell-1-axis-title-x: wt
      text cell-2-axis-title-y: qsec
      text cell-2-axis-title-x: hp
      text cell-2-legend: cyl_f | 4 | 6 | 8
      model cell-1-panel-1-1 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
      model cell-1-axis-y-4 (no meta)
      model cell-1-axis-x-3 (no meta)
      model cell-2-panel-1-1 cell=cell-2 cartesian=TRUE
        x: continuous identity aes=x data=[52, 335] grid=TRUE/TRUE
        y: continuous identity aes=y data=[14.5, 22.9] grid=TRUE/TRUE
      model cell-2-axis-y-4 (no meta)
      model cell-2-axis-x-4 (no meta)
      model cell-2-legend (no meta)
      lint scales: cell-1 color(3); cell-2 color(3)

# ink: an SVG hash per case (macOS only)

    Code
      cat(paste(lm_ids, hashes), sep = "\n")
    Output
      case 01 d611739dca8a1df6434c1fa9f032ef62
      case 02 09ecf55a59364fa25d6032fee00e63f9
      case 03 ceb6b7db40215d21e450413a04b972b4
      case 04 a02ccd7cdeac9ed3f6968c7a4c7c3ec8
      case 05 e4b1da546e1bd2ea503969c45ce396ec
      case 06 cad7a1999a3941b3ea23f2451d5c2b60
      case 07 c9207ae0fad1c606abb6b5ba2313f9fd
      case 08 7e4e8c023bb3021a54b4850a0cff66d2
      case 09 9644557831054822ae9c53d7807fe79c
      case 10 d53cbeee4b802bec7e2695a5991253ef
      case 11 b22b85f66836597b76dd2f9d2b4605d4
      case 12 cf1f01f062e5e6ae8fe0e3c1906148d3
      case 13 fd8037876952ede51df2297f61382a3c
      case 14 28971139defac367771fbba60f639818
      case 15 7c80c49be06e48611843f9b0df72ad71
      case 16 2aa4bede04cbd4a99509d34891081720
      case 17 7a89006d3aa233285cdd96bc190af348
      case 18 5449d84a3d988362087072b4ee112dd1
      case 19 6d382e9ea23500d73dc1cdba02246146 effa5acea48dd75a5f3c89e3e890f78b
      case 20 187cd5b0dd6fe132ac4dff56717b507f
      case 21 b1d17b74f620dc1dd2e9267c9769c7a2
      case 22 38ee93a16672343763d0114f5f309fb8
      case 23 2517f90582c85c3b6ebab239079a1d29
      case 24 bc415d6901c8f54c18a28f49314f00da
      case 25 94f9836a60eb65fd02d439131c80ca4a
      case 26 eaa0cec1b689f0926ac5f5961eef526c
      case 27 a2e6d164037c6121b2457956d5f855d6
      case 28 c0690e0f9a88142aae004c1cea807398
      case 29 5d7713f1a37aebd32c3232e91b42d39e
      case 30 0877d05a0946e2f486a0d6cd803ed44b
      case 31 e4d39774d6ff63e8957d01e6fb83a487
      case 32 5beb33eccdf5f3ede57f0a7f201b0302
      case 33 70c3873524d853b9ff19eb9b84b76ac3
      case 34 1a5c7456c896fc62c24ab2103872d06c
      case 35 e9559227aae00214671e32e5d9eaa4a8
      case 36 fb7184d1e6680e35949c4b5d1c3509ee c0cc8efd079ea6a894eda0f91d5bac58
      case 37 cc0806737d42beaa51420bb699b0cdc6
      case 38 461622b7c5faf488cbee638152534113 c852ef0035b368a600b8e9ad28c7cee0
      case 39 b461a5ed123a09609832bc3af9cca894 aebfe93619d640770762677a1a756c0a
      case 40 8cf1e19937448aaf883cc0b704730274
      case 41 0c8f0fa0150d3d0f1a9fec6c1675f4b1
      case 42 c922dca316e6feba1369cbab863c0073 0cbf27f453498cd6bfb9311b7dd95fef
      case 43 de8d500d0cb5a22b68dca4d7f082b38f
      case 44 9120810fda214de0bbfca5dcf4e212b7
      case 45 46c8a1628efc6b42b79b9a94ddca487f
      case 46 1148ed02fea070b3d8b70848ea8bcecc
      case 47 7dc88352834b4e2686f66dfe38047e49
      case 48 13843883b7597a04f0bc5481439017e3
      case 49 28625057ddfd1c8b87d29064ed342450
      case 50 d235b6e4f649f9023d750ca9cc7c33e7
      case 51 3d1e2e499653e5d482f8076371c93c37
      case 52 69eb9cff0489c18f72d6b561bd7e635d
      case 53 e7c05b330cd807ce3402437abd6643a6
      case 54 444691eedcf9bb625436d3b3912f853e b94b7db7d15cc017d715a3aec1dde2fa
      case 55 57c30eee23343363710b66876abb7b98
      case 56 92f6e27ccdff652a6f19c933e1bdda22 d8380958dd1dc17e536045da0af942ad
      case 57 ee19379d37a79d27ef66e55962089b69
      case 58 d06720b2b1e879975eee1a4b10000e24
      case 59 ef3f05fef99caac118aad54252c5e71f
      case 60 c9001d7779683d216d38b7face150daf
      case 61 659e268905ebc899e47c0f166339bc3e 139859ac6e70b5e8aa8d8f8b401ebae0
      case 62 b0e849a325f2427809a9e40fb30717e8 8ce758a88a82cdaddb9b3f16fe0c035f
      case 63 error
      case 64 error
      case 65 error
      case 66 error
      case 67 error
      case 68 error
      case 69 error
      case 70 error
      case 71 error
      case 72 322b7c60e0a19bf3228e9d33847fd8f1
      case 73 755d6f93b88a795b77a9c6029bf31177
      case 74 99072a214360726c293eccdbd55f4c27
      case 75 2e2a83dfa81941cc5b397ca26482df2c
      case 76 2484603c459f98cb54530d92007e6033
      case 77 053b776f9b5f4f631306bf7ab58dc5a9
      case 78 c8636710eb388ce548df48ddfaa82623
      case 79 16e79cdf86635aad56430cfb318efbb9
      case 80 220cb045a01227da3ef33af763e137ae
      case 81 220cb045a01227da3ef33af763e137ae
      case 82 adb05e12748ec09bc64afe8329288cc8
      case 83 6090229debec3e9219326e76d84f3dfd
      case 84 e2cc608e474e2c571a03bcd448631b06
      case 85 029db5915ea0a77012594d7b1b6720f2
      case 86 error
      case 87 440729c861023db1a8b9b91cccfd6fd2
      case 88 cf15491184063d8079238fa9f021f8f5 eb58480ff25ed49b55011edaec902ec9
      case 89 7cf20e7992ea2255a6f66104e64ee083
      case 90 782dda0d09b017ede303647669e61002
      case 91 904783a17adf10a05e92f37cc724de3f
      case 92 28bf7feac467e3dc87d38042bcb215bb
      case 93 69649e9256ee02a17756cfc52191e0e8
      case 94 f39180630db8bc434daa00928e86659b
      case 95 58ad4980c2b728e4e4e74bc7cddacb89
      case 96 53bb4a1ad63410fc06b296645e2d0bc2
      case 97 3536558440831f3bd9875a17453e510e
      case 98 19f8b734f7aaddd6de81bde566117a67
      case 99 cfd16f195402bcc335ca790eabae4c46
      case 100 52539330b3df68216fdf6c15e44573ea
      case 101 51a3d75a51abe1291ac66463bb99d69e
      case 102 51a3d75a51abe1291ac66463bb99d69e
      case 103 5a9c6ba66885b7ca9cf37336b104001c
      case 104 75c23d025d488817a3f9fad734e2c4f1
      case 105 9b2891de56c31dff5b358e2c6ed3a394
      case 106 606f33ef562700e932f1d725ede39995
      case 107 189f83b19fb2df088317a44870367c1c
      case 108 f7a6fef7926d4ae59d620989ec189d2d
      case 109 0b617b6a2c77740b6a7b966dbbe41cf0
      case 110 f1e705cc41d974c9ddd14eb2fff40603
      case 111 06b6ff46b57dffb94e60f1a3dee58d9e
      case 112 e300ef099a85db65841d6e10bc23a9ac
      case 113 810ee4e526b34e22958afd0b5c674dfb
      case 114 3ee3d63623caab6fad57199b8897bc7a
      case 115 1c99ff7db4583fc7c99e0cd693da5a0d

