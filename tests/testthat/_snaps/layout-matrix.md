# case 01: container=single facet=none legend=none sec=none coord=cartesian marginal=none inset=none xlab=short page=normal titles=none interact=none anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=single facet=none legend=none sec=none coord=cartesian marginal=none inset=none xlab=short page=normal titles=none interact=none anim=none
      plot
        plot-background
        panel-area
          panel-1-1 {layer-1-point-g1, layer-1-point-g2, layer-1-point-g3}
          axis-y-1
          axis-x-3
          axis-title-y
          axis-title-x
      pan: panel-1-1
      text axis-title-y: mpg
      text axis-title-x: wt
      model plot-background (no meta)
      model panel-1-1 cartesian=TRUE
        x: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
      model axis-y-1 (no meta)
      model axis-x-3 (no meta)
      lint scales: color(3)

# case 07: container=fallback facet=wrap legend=none sec=y coord=sf marginal=none inset=panel xlab=long page=normal titles=none interact=selection anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=fallback facet=wrap legend=none sec=y coord=sf marginal=none inset=panel xlab=long page=normal titles=none interact=selection anim=none
      note: secondary axes left out: a map rejects them (VP-259)
      warning: Not enough room for the panels: left out the cell y-axis titles, cell y tick labels (with their ticks), cell x tick labels (with their ticks), inset title, inset x-axis title, inset x tick labels (with their ticks), inset y-axis title, and inset y tick labels (with their ticks).
      ! The panels still have almost no room.
      i Make the plot (or its composition cell) wider, or the inset larger, to keep them.
      cell-1-plot
        cell-1-plot-background
        cell-1-panel-area
          cell-1-panel-1-1 {layer-1-sf-g1, layer-1-sf-g2, layer-1-sf-g3, layer-1-sf-g4, layer-1-sf-g5, layer-1-sf-g6, layer-1-sf-g7, layer-1-sf-g8}
          cell-1-panel-1-2 {layer-1-sf-g9, layer-1-sf-g10, layer-1-sf-g11, layer-1-sf-g12, layer-1-sf-g13, layer-1-sf-g14, layer-1-sf-g15, layer-1-sf-g16}
          cell-1-panel-2-1 {layer-1-sf-g17, layer-1-sf-g18, layer-1-sf-g19, layer-1-sf-g20, layer-1-sf-g21, layer-1-sf-g22, layer-1-sf-g23, layer-1-sf-g24}
          cell-1-strip-1-1
          cell-1-strip-1-2
          cell-1-strip-2-1
          cell-1-axis-title-x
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
          cell-2-strip-1-1
          cell-2-strip-1-2
          cell-2-strip-2-1
          cell-2-axis-title-x
      pan: cell-1-panel-1-1, cell-1-panel-1-2, cell-1-panel-2-1, cell-1-inset-1-panel-1-1, cell-2-panel-1-1, cell-2-panel-1-2, cell-2-panel-2-1
      text cell-1-panel-1-1: 82°W | 81°W | 80°W | 79°W | 78°W | 77°W | 76°W | 35.8°N | 36°N | 36.2°N | 36.4°N | 36.6°N
      text cell-1-panel-1-2: 82°W | 81°W | 80°W | 79°W | 78°W | 77°W | 76°W | 35.8°N | 36°N | 36.2°N | 36.4°N | 36.6°N
      text cell-1-panel-2-1: 82°W | 81°W | 80°W | 79°W | 78°W | 77°W | 76°W | 35.8°N | 36°N | 36.2°N | 36.4°N | 36.6°N
      text cell-1-strip-1-1: a
      text cell-1-strip-1-2: b
      text cell-1-strip-2-1: c
      text cell-1-axis-title-x: x
      text cell-2-panel-1-1: 82°W | 81°W | 80°W | 79°W | 78°W | 77°W | 76°W | 35.8°N | 36°N | 36.2°N | 36.4°N | 36.6°N
      text cell-2-panel-1-2: 82°W | 81°W | 80°W | 79°W | 78°W | 77°W | 76°W | 35.8°N | 36°N | 36.2°N | 36.4°N | 36.6°N
      text cell-2-panel-2-1: 82°W | 81°W | 80°W | 79°W | 78°W | 77°W | 76°W | 35.8°N | 36°N | 36.2°N | 36.4°N | 36.6°N
      text cell-2-strip-1-1: a
      text cell-2-strip-1-2: b
      text cell-2-strip-2-1: c
      text cell-2-axis-title-x: x
      key cell-1:p1-1:l1 (8)
      key cell-1:p1-2:l1 (8)
      key cell-1:p2-1:l1 (8)
      key cell-2:p1-1:l1 (8)
      key cell-2:p1-2:l1 (8)
      key cell-2:p2-1:l1 (8)
      model cell-1-plot-background (no meta)
      model cell-1-panel-1-1 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=x data=[-82.0778, -75.7732] grid=TRUE/TRUE
        y: continuous identity aes=y data=[35.8155, 36.5896] grid=TRUE/TRUE
      model cell-1-panel-1-2 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=x data=[-82.0778, -75.7732] grid=TRUE/TRUE
        y: continuous identity aes=y data=[35.8155, 36.5896] grid=TRUE/TRUE
      model cell-1-panel-2-1 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=x data=[-82.0778, -75.7732] grid=TRUE/TRUE
        y: continuous identity aes=y data=[35.8155, 36.5896] grid=TRUE/TRUE
      model cell-1-strip-1-1 (no meta)
      model cell-1-strip-1-2 (no meta)
      model cell-1-strip-2-1 (no meta)
      model cell-1-inset-1-plot-background (no meta)
      model cell-1-inset-1-panel-1-1 cell=cell-1:inset-1 cartesian=TRUE
        x: continuous identity aes=x data=[8.72143, 35.5786] grid=TRUE/TRUE
        y: continuous identity aes=y data=[0, 8] grid=TRUE/TRUE
      model cell-2-plot-background (no meta)
      model cell-2-panel-1-1 cell=cell-2 cartesian=TRUE
        x: continuous identity aes=x data=[-82.0778, -75.7732] grid=TRUE/TRUE
        y: continuous identity aes=y data=[35.8155, 36.5896] grid=TRUE/TRUE
      model cell-2-panel-1-2 cell=cell-2 cartesian=TRUE
        x: continuous identity aes=x data=[-82.0778, -75.7732] grid=TRUE/TRUE
        y: continuous identity aes=y data=[35.8155, 36.5896] grid=TRUE/TRUE
      model cell-2-panel-2-1 cell=cell-2 cartesian=TRUE
        x: continuous identity aes=x data=[-82.0778, -75.7732] grid=TRUE/TRUE
        y: continuous identity aes=y data=[35.8155, 36.5896] grid=TRUE/TRUE
      model cell-2-strip-1-1 (no meta)
      model cell-2-strip-1-2 (no meta)
      model cell-2-strip-2-1 (no meta)
      meta cell-1:p1-1:l1: legend=8 cond=8 join=8
      meta cell-1:p1-2:l1: legend=8 cond=8 join=8
      meta cell-1:p2-1:l1: legend=8 cond=8 join=8
      meta cell-2:p1-1:l1: legend=8 cond=8 join=8
      meta cell-2:p1-2:l1: legend=8 cond=8 join=8
      meta cell-2:p2-1:l1: legend=8 cond=8 join=8
      cond: cell-1:pick:fill, cell-2:pick:fill
      lint scales: cell-1-inset-1 none; cell-1 fill(3); cell-2 fill(3)

# case 10: container=indep facet=wrap legend=bottom sec=both coord=cartesian marginal=none inset=none xlab=long page=normal titles=titles interact=keys anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=indep facet=wrap legend=bottom sec=both coord=cartesian marginal=none inset=none xlab=long page=normal titles=titles interact=keys anim=none
      warning: Not enough width for the panels: left out the cell secondary x tick labels (with their ticks) and cell x tick labels (with their ticks).
      i Make the plot (or its composition cell) wider to keep them.
      cell-1-plot
        cell-1-plot-background
        cell-1-panel-area
          cell-1-panel-1-1 {layer-1-point-g1, layer-1-point-g2, layer-1-point-g3}
          cell-1-panel-1-2 {layer-1-point-g4, layer-1-point-g5}
          cell-1-panel-2-1 {layer-1-point-g6, layer-1-point-g7, layer-1-point-g8}
          cell-1-axis-y-4
          cell-1-axis-y-7
          cell-1-axis-y2-4
          cell-1-axis-y2-7
          cell-1-strip-1-1
          cell-1-strip-1-2
          cell-1-strip-2-1
          cell-1-axis-title-y
          cell-1-axis-title-x
          cell-1-axis-title-x2
          cell-1-legend
      cell-2-plot
        cell-2-plot-background
        cell-2-panel-area
          cell-2-panel-1-1 {layer-1-point-g9, layer-1-point-g10, layer-1-point-g11}
          cell-2-axis-y-3
          cell-2-axis-x-3
          cell-2-axis-y2-3
          cell-2-axis-x2-3
          cell-2-axis-title-y
          cell-2-axis-title-x
          cell-2-axis-title-x2
          cell-2-legend
      pan: cell-1-panel-1-1, cell-1-panel-1-2, cell-1-panel-2-1, cell-2-panel-1-1
      text <root>: A title | A subtitle | A caption
      text cell-1-strip-1-1: 3
      text cell-1-strip-1-2: 4
      text cell-1-strip-2-1: 5
      text cell-1-axis-title-y: mpg
      text cell-1-axis-title-x: wt
      text cell-1-axis-title-x2: twice
      text cell-1-legend: cyl_f | 4 | 6 | 8
      text cell-2-axis-title-y: qsec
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
      model cell-1-panel-1-2 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
      model cell-1-panel-2-1 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
      model cell-1-axis-y-4 (no meta)
      model cell-1-axis-y-7 (no meta)
      model cell-1-axis-y2-4 (no meta)
      model cell-1-axis-y2-7 (no meta)
      model cell-1-strip-1-1 (no meta)
      model cell-1-strip-1-2 (no meta)
      model cell-1-strip-2-1 (no meta)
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

# case 15: container=vtable facet=none legend=right sec=none coord=cartesian marginal=none inset=none xlab=short page=normal titles=none interact=none anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=vtable facet=none legend=right sec=none coord=cartesian marginal=none inset=none xlab=short page=normal titles=none interact=none anim=none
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

# case 17: container=as_mark facet=wrap legend=right sec=none coord=polar marginal=none inset=none xlab=long page=normal titles=none interact=selection anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=as_mark facet=wrap legend=right sec=none coord=polar marginal=none inset=none xlab=long page=normal titles=none interact=selection anim=none
      warning: Not enough room for the panels: left out the mark plot angle and radius labels.
      i Make the plot drawn as a mark larger (its `width` / `height`) to keep them.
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
                mark-1-panel-2-1 {layer-1-point-g7, layer-1-point-g8, layer-1-point-g9}
                mark-1-strip-1-1
                mark-1-strip-1-2
                mark-1-strip-2-1
                mark-1-legend
          axis-y-1
          axis-x-3
          axis-title-y
          axis-title-x
      pan: panel-1-1
      text mark-1-strip-1-1: 3
      text mark-1-strip-1-2: 4
      text mark-1-strip-2-1: 5
      text mark-1-legend: cyl_f | 4 | 6 | 8
      text axis-title-y: y
      text axis-title-x: x
      key legend:color (3)
      key mark-1:p1-1:l1 (15)
      key mark-1:p1-2:l1 (12)
      key mark-1:p2-1:l1 (5)
      model plot-background (no meta)
      model panel-1-1 cartesian=TRUE
        x: continuous identity aes=x data=[0, 10] grid=TRUE/TRUE
        y: continuous identity aes=y data=[0, 10] grid=TRUE/TRUE
      model mark-1-plot-background (no meta)
      model mark-1-panel-1-1 (no meta)
      model mark-1-panel-1-2 (no meta)
      model mark-1-panel-2-1 (no meta)
      model mark-1-strip-1-1 (no meta)
      model mark-1-strip-1-2 (no meta)
      model mark-1-strip-2-1 (no meta)
      model mark-1-legend (no meta)
      model axis-y-1 (no meta)
      model axis-x-3 (no meta)
      meta legend:color: legend_for=3 tooltip=3
      meta mark-1:p1-1:l1: legend=15 cond=15 join=15
      meta mark-1:p1-2:l1: legend=12 cond=12 join=12
      meta mark-1:p2-1:l1: legend=5 cond=5 join=5
      cond: pick:color
      lint scales: none

# case 21: container=hconcat facet=none legend=bottom sec=none coord=flip marginal=none inset=none xlab=short page=normal titles=none interact=none anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=hconcat facet=none legend=bottom sec=none coord=flip marginal=none inset=none xlab=short page=normal titles=none interact=none anim=none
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
      text cell-1-axis-title-y: wt
      text cell-1-axis-title-x: mpg
      text cell-1-legend: cyl_f | 4 | 6 | 8
      text cell-2-axis-title-y: hp
      text cell-2-axis-title-x: qsec
      text cell-2-legend: cyl_f | 4 | 6 | 8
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
      lint scales: cell-1 color(3); cell-2 color(3)

# case 22: container=hconcat facet=none legend=inside sec=x coord=cartesian marginal=none inset=none xlab=short page=normal titles=titles interact=selection anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=hconcat facet=none legend=inside sec=x coord=cartesian marginal=none inset=none xlab=short page=normal titles=titles interact=selection anim=none
      cell-1-panel-1-1 {layer-1-point-g1, layer-1-point-g2, layer-1-point-g3}
      cell-1-axis-y-8
      cell-1-axis-x-3
      cell-1-axis-x2-3
      cell-1-axis-title-y
      cell-1-axis-title-x
      cell-1-axis-title-x2
      cell-1-legend-inside-anchor
        cell-1-legend
      cell-2-panel-1-1 {layer-1-point-g4, layer-1-point-g5, layer-1-point-g6}
      cell-2-axis-y-8
      cell-2-axis-x-8
      cell-2-axis-x2-8
      cell-2-axis-title-y
      cell-2-axis-title-x
      cell-2-axis-title-x2
      cell-2-legend-inside-anchor
        cell-2-legend
      pan: cell-1-panel-1-1, cell-2-panel-1-1
      text <root>: A title | A subtitle | A caption
      text cell-1-axis-title-y: mpg
      text cell-1-axis-title-x: wt
      text cell-1-axis-title-x2: twice
      text cell-1-legend: cyl_f | 4 | 6 | 8
      text cell-2-axis-title-y: qsec
      text cell-2-axis-title-x: hp
      text cell-2-axis-title-x2: twice
      text cell-2-legend: cyl_f | 4 | 6 | 8
      key cell-1:p1-1:l1 (32)
      key cell-2:p1-1:l1 (32)
      key legend:color (6)
      model cell-1-panel-1-1 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
      model cell-1-axis-y-8 (no meta)
      model cell-1-axis-x-3 (no meta)
      model cell-1-axis-x2-3 (no meta)
      model cell-1-legend (no meta)
      model cell-2-panel-1-1 cell=cell-2 cartesian=TRUE
        x: continuous identity aes=x data=[52, 335] grid=TRUE/TRUE
        y: continuous identity aes=y data=[14.5, 22.9] grid=TRUE/TRUE
      model cell-2-axis-y-8 (no meta)
      model cell-2-axis-x-8 (no meta)
      model cell-2-axis-x2-8 (no meta)
      model cell-2-legend (no meta)
      meta cell-1:p1-1:l1: legend=32 cond=32 join=32
      meta cell-2:p1-1:l1: legend=32 cond=32 join=32
      meta legend:color: legend_for=6 tooltip=6
      cond: cell-1:pick:color, cell-2:pick:color
      lint scales: cell-1 color(3); cell-2 color(3)

# case 25: container=vconcat facet=none legend=right sec=both coord=cartesian marginal=none inset=none xlab=short page=normal titles=none interact=tooltip anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=vconcat facet=none legend=right sec=both coord=cartesian marginal=none inset=none xlab=short page=normal titles=none interact=tooltip anim=none
      cell-1-panel-1-1 {layer-1-point-g1, layer-1-point-g2, layer-1-point-g3}
      cell-1-axis-y-6
      cell-1-axis-x-3
      cell-1-axis-y2-6
      cell-1-axis-x2-3
      cell-1-axis-title-y
      cell-1-axis-title-x
      cell-1-axis-title-x2
      cell-1-legend
      cell-2-panel-1-1 {layer-1-point-g4, layer-1-point-g5, layer-1-point-g6}
      cell-2-axis-y-16
      cell-2-axis-x-3
      cell-2-axis-y2-16
      cell-2-axis-x2-3
      cell-2-axis-title-y
      cell-2-axis-title-x
      cell-2-axis-title-x2
      cell-2-legend
      pan: cell-1-panel-1-1, cell-2-panel-1-1
      text cell-1-axis-title-y: mpg
      text cell-1-axis-title-x: wt
      text cell-1-axis-title-x2: twice
      text cell-1-legend: cyl_f | 4 | 6 | 8
      text cell-2-axis-title-y: qsec
      text cell-2-axis-title-x: hp
      text cell-2-axis-title-x2: twice
      text cell-2-legend: cyl_f | 4 | 6 | 8
      key cell-1:p1-1:l1 (32)
      key cell-2:p1-1:l1 (32)
      key legend:color (6)
      model cell-1-panel-1-1 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
      model cell-1-axis-y-6 (no meta)
      model cell-1-axis-x-3 (no meta)
      model cell-1-axis-y2-6 (no meta)
      model cell-1-axis-x2-3 (no meta)
      model cell-1-legend (no meta)
      model cell-2-panel-1-1 cell=cell-2 cartesian=TRUE
        x: continuous identity aes=x data=[52, 335] grid=TRUE/TRUE
        y: continuous identity aes=y data=[14.5, 22.9] grid=TRUE/TRUE
      model cell-2-axis-y-16 (no meta)
      model cell-2-axis-x-3 (no meta)
      model cell-2-axis-y2-16 (no meta)
      model cell-2-axis-x2-3 (no meta)
      model cell-2-legend (no meta)
      meta cell-1:p1-1:l1: tooltip=32 legend=32 join=32
      meta cell-2:p1-1:l1: tooltip=32 legend=32 join=32
      meta legend:color: tooltip=6 legend_for=6
      lint scales: cell-1 color(3); cell-2 color(3)

# case 27: container=vconcat facet=none legend=collect sec=y coord=cartesian marginal=none inset=none xlab=short page=normal titles=titles interact=keys anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=vconcat facet=none legend=collect sec=y coord=cartesian marginal=none inset=none xlab=short page=normal titles=titles interact=keys anim=none
      legend
      cell-1-panel-1-1 {layer-1-point-g1, layer-1-point-g2, layer-1-point-g3}
      cell-1-axis-y-6
      cell-1-axis-x-3
      cell-1-axis-y2-6
      cell-1-axis-title-y
      cell-1-axis-title-x
      cell-2-panel-1-1 {layer-1-point-g4, layer-1-point-g5, layer-1-point-g6}
      cell-2-axis-y-14
      cell-2-axis-x-3
      cell-2-axis-y2-14
      cell-2-axis-title-y
      cell-2-axis-title-x
      pan: cell-1-panel-1-1, cell-2-panel-1-1
      text <root>: A title | A subtitle | A caption
      text legend: cyl_f | 4 | 6 | 8
      text cell-1-axis-title-y: mpg
      text cell-1-axis-title-x: wt
      text cell-2-axis-title-y: qsec
      text cell-2-axis-title-x: hp
      key cell-1 (32)
      key cell-2 (32)
      key legend:color (3)
      model legend (no meta)
      model cell-1-panel-1-1 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
      model cell-1-axis-y-6 (no meta)
      model cell-1-axis-x-3 (no meta)
      model cell-1-axis-y2-6 (no meta)
      model cell-2-panel-1-1 cell=cell-2 cartesian=TRUE
        x: continuous identity aes=x data=[52, 335] grid=TRUE/TRUE
        y: continuous identity aes=y data=[14.5, 22.9] grid=TRUE/TRUE
      model cell-2-axis-y-14 (no meta)
      model cell-2-axis-x-3 (no meta)
      model cell-2-axis-y2-14 (no meta)
      meta cell-1: legend=32 join=32
      meta cell-2: legend=32 join=32
      meta legend:color: legend_for=3 tooltip=3
      lint scales: cell-1 color(3); cell-2 color(3)
      lint legends: legend(3)

# case 33: container=nested facet=none legend=right sec=y coord=cartesian marginal=none inset=plot xlab=short page=normal titles=none interact=keys anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=nested facet=none legend=right sec=y coord=cartesian marginal=none inset=plot xlab=short page=normal titles=none interact=keys anim=none
      warning: Not enough room for the panels: left out the inset title, inset x-axis title, inset x tick labels (with their ticks), and inset y-axis title.
      ! The panels still have almost no room.
      i Make the inset larger to keep them.
      cell-1-plot
        cell-1-plot-background
        cell-1-panel-area
          cell-1-panel-1-1 {layer-1-point-g1, layer-1-point-g2, layer-1-point-g3}
          cell-1-axis-y-1
          cell-1-axis-x-3
          cell-1-axis-y2-1
          cell-1-axis-title-y
          cell-1-axis-title-x
          cell-1-legend
          cell-1-inset-1
            cell-1-inset-1-plot
              cell-1-inset-1-plot-background
              cell-1-inset-1-panel-area
                cell-1-inset-1-panel-1-1 {layer-1-bar-g4}
                cell-1-inset-1-axis-y-1
      cell-2-plot
        cell-2-plot-background
        cell-2-panel-area
          cell-2-panel-1-1 {layer-1-point-g5, layer-1-point-g6, layer-1-point-g7}
          cell-2-axis-y-1
          cell-2-axis-x-3
          cell-2-axis-y2-1
          cell-2-axis-title-y
          cell-2-axis-title-x
          cell-2-legend
      cell-3-panel-1-1 {layer-1-point-g8, layer-1-point-g9, layer-1-point-g10}
      cell-3-axis-y-4
      cell-3-axis-x-3
      cell-3-axis-y2-4
      cell-3-axis-title-y
      cell-3-axis-title-x
      cell-3-legend
      cell-4-panel-1-1 {layer-1-point-g11, layer-1-point-g12, layer-1-point-g13}
      cell-4-axis-y-12
      cell-4-axis-x-3
      cell-4-axis-y2-12
      cell-4-axis-title-y
      cell-4-axis-title-x
      cell-4-legend
      pan: cell-1-panel-1-1, cell-1-inset-1-panel-1-1, cell-2-panel-1-1, cell-3-panel-1-1, cell-4-panel-1-1
      text cell-1-axis-title-y: mpg
      text cell-1-axis-title-x: wt
      text cell-1-legend: cyl_f | 4 | 6 | 8
      text cell-2-axis-title-y: qsec
      text cell-2-axis-title-x: hp
      text cell-2-legend: cyl_f | 4 | 6 | 8
      text cell-3-axis-title-y: drat
      text cell-3-axis-title-x: disp
      text cell-3-legend: cyl_f | 4 | 6 | 8
      text cell-4-axis-title-y: hp
      text cell-4-axis-title-x: qsec
      text cell-4-legend: cyl_f | 4 | 6 | 8
      key cell-1 (32)
      key cell-2 (32)
      key cell-3 (32)
      key cell-4 (32)
      key legend:color (12)
      model cell-1-plot-background (no meta)
      model cell-1-panel-1-1 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
      model cell-1-axis-y-1 (no meta)
      model cell-1-axis-x-3 (no meta)
      model cell-1-axis-y2-1 (no meta)
      model cell-1-legend (no meta)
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
      model cell-2-axis-y2-1 (no meta)
      model cell-2-legend (no meta)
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
      lint scales: cell-1-inset-1 none; cell-1 color(3); cell-2 color(3); cell-3 color(3); cell-4 color(3)

# case 38: container=single facet=none legend=none sec=none coord=flip marginal=none inset=none xlab=short page=normal titles=none interact=tooltip anim=states

    Code
      cat(lines, sep = "\n")
    Output
      container=single facet=none legend=none sec=none coord=flip marginal=none inset=none xlab=short page=normal titles=none interact=tooltip anim=states
      warning: Some keyframes will cut rather than tween.
      * "3 -> 4", "4 -> 5", and "5 -> 3": some marks cannot be matched between the states (an unkeyed decoration that comes and goes, or a line or path whose number of points changes and cannot be morphed), so they switch halfway through instead of moving.
      i Marks are matched by their identity (see `animate()`); one that is only in one state fades in or out.
      -- frame 1
      plot
        plot-background
        panel-area
          panel-1-1 {layer-1-point-g1, layer-1-point-g2, layer-1-point-g3, layer-2-line-g4, layer-2-line-g5, layer-2-line-g6}
          axis-y-1
          axis-x-3
          axis-title-y
          axis-title-x
      pan: panel-1-1
      text axis-title-y: wt
      text axis-title-x: mpg
      key <bare> (26)
      -- frame 3
      plot
        plot-background
        panel-area
          panel-1-1 {layer-1-point-g1, layer-1-point-g2, layer-1-point-g3, layer-2-line-g4, layer-2-line-g5, layer-2-line-g6}
          axis-y-1
          axis-x-3
          axis-title-y
          axis-title-x
      pan: panel-1-1
      text axis-title-y: wt
      text axis-title-x: mpg
      key <bare> (18)
      -- keyframe first
      model plot-background (no meta)
      model panel-1-1 cartesian=TRUE
        x: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
        y: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
      model axis-y-1 (no meta)
      model axis-x-3 (no meta)
      meta <bare>: tooltip=15 legend=15
      -- keyframe last
      model plot-background (no meta)
      model panel-1-1 cartesian=TRUE
        x: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
        y: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
      model axis-y-1 (no meta)
      model axis-x-3 (no meta)
      meta <bare>: tooltip=5 legend=5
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

# case 42: container=single facet=none legend=none sec=none coord=cartesian marginal=density inset=none xlab=short page=normal titles=none interact=none anim=states

    Code
      cat(lines, sep = "\n")
    Output
      container=single facet=none legend=none sec=none coord=cartesian marginal=density inset=none xlab=short page=normal titles=none interact=none anim=states
      warning: Some keyframes will cut rather than tween.
      * "3 -> 4", "4 -> 5", and "5 -> 3": some marks cannot be matched between the states (an unkeyed decoration that comes and goes, or a line or path whose number of points changes and cannot be morphed), so they switch halfway through instead of moving.
      i Marks are matched by their identity (see `animate()`); one that is only in one state fades in or out.
      -- frame 1
      plot
        plot-background
        panel-area
          panel-1-1 {layer-1-point-g1, layer-1-point-g2, layer-1-point-g3, layer-2-line-g4, layer-2-line-g5, layer-2-line-g6}
          marginal-top
          marginal-right
          axis-y-3
          axis-x-3
          axis-title-y
          axis-title-x
      pan: panel-1-1
      text axis-title-y: mpg
      text axis-title-x: wt
      key <bare> (26)
      -- frame 3
      plot
        plot-background
        panel-area
          panel-1-1 {layer-1-point-g1, layer-1-point-g2, layer-1-point-g3, layer-2-line-g4, layer-2-line-g5, layer-2-line-g6}
          marginal-top
          marginal-right
          axis-y-3
          axis-x-3
          axis-title-y
          axis-title-x
      pan: panel-1-1
      text axis-title-y: mpg
      text axis-title-x: wt
      key <bare> (18)
      -- keyframe first
      model plot-background (no meta)
      model panel-1-1 cartesian=TRUE
        x: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
      model axis-y-3 (no meta)
      model axis-x-3 (no meta)
      -- keyframe last
      model plot-background (no meta)
      model panel-1-1 cartesian=TRUE
        x: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
      model axis-y-3 (no meta)
      model axis-x-3 (no meta)
      lint scales: color(3)

# case 46: container=indep facet=none legend=collect sec=none coord=cartesian marginal=density inset=plot xlab=short page=normal titles=none interact=none anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=indep facet=none legend=collect sec=none coord=cartesian marginal=density inset=plot xlab=short page=normal titles=none interact=none anim=none
      warning: Not enough room for the panels: left out the inset title and inset y-axis title.
      i Make the inset larger to keep them.
      cell-1-plot
        cell-1-plot-background
        cell-1-panel-area
          cell-1-panel-1-1 {layer-1-point-g1, layer-1-point-g2, layer-1-point-g3}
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
                cell-1-inset-1-panel-1-1 {layer-1-bar-g4}
                cell-1-inset-1-axis-y-1
                cell-1-inset-1-axis-x-3
                cell-1-inset-1-axis-title-x
      cell-2-plot
        cell-2-plot-background
        cell-2-panel-area
          cell-2-panel-1-1 {layer-1-point-g5, layer-1-point-g6, layer-1-point-g7}
          cell-2-axis-y-1
          cell-2-axis-x-3
          cell-2-axis-title-y
          cell-2-axis-title-x
      legend
      pan: cell-1-panel-1-1, cell-1-inset-1-panel-1-1, cell-2-panel-1-1
      text cell-1-axis-title-y: mpg
      text cell-1-axis-title-x: wt
      text cell-1-inset-1-axis-title-x: mpg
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
      model cell-1-inset-1-axis-y-1 (no meta)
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
      warning: Not enough room for the panels: left out the inset title, inset x-axis title, inset x tick labels (with their ticks), inset y-axis title, and inset y tick labels (with their ticks).
      ! The panels still have almost no room.
      i Make the inset larger to keep them.
      cell-1-plot
        cell-1-plot-background
        cell-1-panel-area
          cell-1-panel-1-1 {layer-1-point-g1, layer-1-point-g2, layer-1-point-g3}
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
                cell-1-inset-1-panel-1-1 {layer-1-bar-g4}
      cell-2-plot
        cell-2-plot-background
        cell-2-panel-area
          cell-2-panel-1-1 {layer-1-point-g5, layer-1-point-g6, layer-1-point-g7}
          cell-2-axis-y-1
          cell-2-axis-x-3
          cell-2-axis-title-y
          cell-2-axis-title-x
      comp-1-legend
      comp-3-legend
      cell-3-panel-1-1 {layer-1-point-g8, layer-1-point-g9, layer-1-point-g10}
      cell-3-axis-y-4
      cell-3-axis-x-3
      cell-3-axis-title-y
      cell-3-axis-title-x
      cell-4-panel-1-1 {layer-1-point-g11, layer-1-point-g12, layer-1-point-g13}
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

# case 48: container=as_mark facet=none legend=none sec=none coord=cartesian marginal=density inset=none xlab=short page=normal titles=none interact=none anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=as_mark facet=none legend=none sec=none coord=cartesian marginal=density inset=none xlab=short page=normal titles=none interact=none anim=none
      plot
        plot-background
        panel-area
          panel-1-1 {layer-1-point-g1}
          panel-1-1-overlay
            mark-1-plot
              mark-1-plot-background
              mark-1-panel-area
                mark-1-panel-1-1 {layer-1-point-g2, layer-1-point-g3, layer-1-point-g4}
                mark-1-marginal-top
                mark-1-marginal-right
                mark-1-axis-y-3
                mark-1-axis-x-3
                mark-1-axis-title-y
                mark-1-axis-title-x
          axis-y-1
          axis-x-3
          axis-title-y
          axis-title-x
      pan: panel-1-1, mark-1-panel-1-1
      text mark-1-axis-title-y: mpg
      text mark-1-axis-title-x: wt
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
      model mark-1-axis-y-3 (no meta)
      model mark-1-axis-x-3 (no meta)
      model axis-y-1 (no meta)
      model axis-x-3 (no meta)
      lint scales: none

# case 54: container=single facet=wrap legend=none sec=none coord=cartesian marginal=none inset=none xlab=short page=normal titles=none interact=tooltip anim=states

    Code
      cat(lines, sep = "\n")
    Output
      container=single facet=wrap legend=none sec=none coord=cartesian marginal=none inset=none xlab=short page=normal titles=none interact=tooltip anim=states
      -- frame 1
      plot
        plot-background
        panel-area
          panel-1-1 {layer-1-point-g1, layer-1-point-g2, layer-1-point-g3, layer-2-line-g4, layer-2-line-g5, layer-2-line-g6}
          panel-1-2 {layer-1-point-g1, layer-1-point-g2, layer-2-line-g3, layer-2-line-g4}
          panel-2-1
          axis-y-2
          axis-y-5
          axis-x-3
          axis-x-5
          strip-1-1
          strip-1-2
          strip-2-1
          axis-title-y
          axis-title-x
      pan: panel-1-1, panel-1-2, panel-2-1
      text strip-1-1: 3
      text strip-1-2: 4
      text strip-2-1: 5
      text axis-title-y: mpg
      text axis-title-x: wt
      key <bare> (31)
      -- frame 3
      plot
        plot-background
        panel-area
          panel-1-1 {layer-1-point-g1, layer-1-point-g2, layer-1-point-g3, layer-2-line-g4, layer-2-line-g5, layer-2-line-g6}
          panel-1-2
          panel-2-1 {layer-1-point-g1, layer-1-point-g2, layer-1-point-g3, layer-2-line-g4, layer-2-line-g5, layer-2-line-g6}
          axis-y-2
          axis-y-5
          axis-x-3
          axis-x-5
          strip-1-1
          strip-1-2
          strip-2-1
          axis-title-y
          axis-title-x
      pan: panel-1-1, panel-1-2, panel-2-1
      text strip-1-1: 3
      text strip-1-2: 4
      text strip-2-1: 5
      text axis-title-y: mpg
      text axis-title-x: wt
      key <bare> (24)
      -- keyframe first
      model plot-background (no meta)
      model panel-1-1 cartesian=TRUE
        x: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
      model panel-1-2 cartesian=TRUE
        x: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
      model panel-2-1 cartesian=TRUE
        x: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
      model axis-y-2 (no meta)
      model axis-y-5 (no meta)
      model axis-x-3 (no meta)
      model axis-x-5 (no meta)
      model strip-1-1 (no meta)
      model strip-1-2 (no meta)
      model strip-2-1 (no meta)
      meta <bare>: tooltip=15 legend=15 join=15
      -- keyframe last
      model plot-background (no meta)
      model panel-1-1 cartesian=TRUE
        x: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
      model panel-1-2 cartesian=TRUE
        x: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
      model panel-2-1 cartesian=TRUE
        x: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
      model axis-y-2 (no meta)
      model axis-y-5 (no meta)
      model axis-x-3 (no meta)
      model axis-x-5 (no meta)
      model strip-1-1 (no meta)
      model strip-1-2 (no meta)
      model strip-2-1 (no meta)
      meta <bare>: tooltip=5 legend=5 join=5
      lint scales: color(3)

# case 55: container=nested facet=none legend=nested_collect sec=both coord=cartesian marginal=none inset=none xlab=short page=normal titles=none interact=none anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=nested facet=none legend=nested_collect sec=both coord=cartesian marginal=none inset=none xlab=short page=normal titles=none interact=none anim=none
      comp-1-legend
      cell-1-panel-1-1 {layer-1-point-g1, layer-1-point-g2, layer-1-point-g3}
      cell-1-axis-y-6
      cell-1-axis-x-3
      cell-1-axis-y2-6
      cell-1-axis-x2-3
      cell-1-axis-title-y
      cell-1-axis-title-x
      cell-1-axis-title-x2
      cell-2-panel-1-1 {layer-1-point-g4, layer-1-point-g5, layer-1-point-g6}
      cell-2-axis-y-16
      cell-2-axis-x-3
      cell-2-axis-y2-16
      cell-2-axis-x2-3
      cell-2-axis-title-y
      cell-2-axis-title-x
      cell-2-axis-title-x2
      comp-2-legend
      cell-3-panel-1-1 {layer-1-point-g7, layer-1-point-g8, layer-1-point-g9}
      cell-3-axis-y-6
      cell-3-axis-x-3
      cell-3-axis-y2-6
      cell-3-axis-x2-3
      cell-3-axis-title-y
      cell-3-axis-title-x
      cell-3-axis-title-x2
      cell-4-panel-1-1 {layer-1-point-g10, layer-1-point-g11, layer-1-point-g12}
      cell-4-axis-y-16
      cell-4-axis-x-3
      cell-4-axis-y2-16
      cell-4-axis-x2-3
      cell-4-axis-title-y
      cell-4-axis-title-x
      cell-4-axis-title-x2
      pan: cell-1-panel-1-1, cell-2-panel-1-1, cell-3-panel-1-1, cell-4-panel-1-1
      text comp-1-legend: cyl_f | 4 | 6 | 8
      text cell-1-axis-title-y: mpg
      text cell-1-axis-title-x: wt
      text cell-1-axis-title-x2: twice
      text cell-2-axis-title-y: qsec
      text cell-2-axis-title-x: hp
      text cell-2-axis-title-x2: twice
      text comp-2-legend: cyl_f | 4 | 6 | 8
      text cell-3-axis-title-y: drat
      text cell-3-axis-title-x: disp
      text cell-3-axis-title-x2: twice
      text cell-4-axis-title-y: hp
      text cell-4-axis-title-x: qsec
      text cell-4-axis-title-x2: twice
      model comp-1-legend (no meta)
      model cell-1-panel-1-1 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
      model cell-1-axis-y-6 (no meta)
      model cell-1-axis-x-3 (no meta)
      model cell-1-axis-y2-6 (no meta)
      model cell-1-axis-x2-3 (no meta)
      model cell-2-panel-1-1 cell=cell-2 cartesian=TRUE
        x: continuous identity aes=x data=[52, 335] grid=TRUE/TRUE
        y: continuous identity aes=y data=[14.5, 22.9] grid=TRUE/TRUE
      model cell-2-axis-y-16 (no meta)
      model cell-2-axis-x-3 (no meta)
      model cell-2-axis-y2-16 (no meta)
      model cell-2-axis-x2-3 (no meta)
      model comp-2-legend (no meta)
      model cell-3-panel-1-1 cell=cell-3 cartesian=TRUE
        x: continuous identity aes=x data=[71.1, 472] grid=TRUE/TRUE
        y: continuous identity aes=y data=[2.76, 4.93] grid=TRUE/TRUE
      model cell-3-axis-y-6 (no meta)
      model cell-3-axis-x-3 (no meta)
      model cell-3-axis-y2-6 (no meta)
      model cell-3-axis-x2-3 (no meta)
      model cell-4-panel-1-1 cell=cell-4 cartesian=TRUE
        x: continuous identity aes=x data=[14.5, 22.9] grid=TRUE/TRUE
        y: continuous identity aes=y data=[52, 335] grid=TRUE/TRUE
      model cell-4-axis-y-16 (no meta)
      model cell-4-axis-x-3 (no meta)
      model cell-4-axis-y2-16 (no meta)
      model cell-4-axis-x2-3 (no meta)
      lint scales: cell-1 color(3); cell-2 color(3); cell-3 color(3); cell-4 color(3)
      lint legends: comp-1-legend(3) comp-2-legend(3)

# case 56: container=single facet=none legend=inside sec=x coord=sf marginal=none inset=none xlab=short page=normal titles=none interact=none anim=states

    Code
      cat(lines, sep = "\n")
    Output
      container=single facet=none legend=inside sec=x coord=sf marginal=none inset=none xlab=short page=normal titles=none interact=none anim=states
      note: secondary axes left out: a map rejects them (VP-259)
      -- frame 1
      plot
        plot-background
        panel-area
          panel-1-1 {layer-1-sf-g1, layer-1-sf-g2, layer-1-sf-g3, layer-1-sf-g4, layer-1-sf-g5, layer-1-sf-g6, layer-1-sf-g7, layer-1-sf-g8}
          axis-y-1
          axis-x-3
          axis-title-y
          axis-title-x
          legend-inside-anchor
            legend
      pan: panel-1-1
      text panel-1-1: 82°W | 81°W | 80°W | 79°W | 78°W | 77°W | 76°W | 35.8°N | 36°N | 36.2°N | 36.4°N | 36.6°N
      text axis-title-y: y
      text axis-title-x: x
      text legend: grp | a | b | c
      key <bare> (16)
      -- frame 3
      plot
        plot-background
        panel-area
          panel-1-1 {layer-1-sf-g1, layer-1-sf-g2, layer-1-sf-g3, layer-1-sf-g4, layer-1-sf-g5, layer-1-sf-g6, layer-1-sf-g7, layer-1-sf-g8}
          axis-y-1
          axis-x-3
          axis-title-y
          axis-title-x
          legend-inside-anchor
            legend
      pan: panel-1-1
      text panel-1-1: 82°W | 81°W | 80°W | 79°W | 78°W | 77°W | 76°W | 35.8°N | 36°N | 36.2°N | 36.4°N | 36.6°N
      text axis-title-y: y
      text axis-title-x: x
      text legend: grp | a | b | c
      key <bare> (16)
      -- keyframe first
      model plot-background (no meta)
      model panel-1-1 cartesian=TRUE
        x: continuous identity aes=x data=[-82.0778, -75.7732] grid=TRUE/TRUE
        y: continuous identity aes=y data=[35.8155, 36.5896] grid=TRUE/TRUE
      model axis-y-1 (no meta)
      model axis-x-3 (no meta)
      model legend (no meta)
      -- keyframe last
      model plot-background (no meta)
      model panel-1-1 cartesian=TRUE
        x: continuous identity aes=x data=[-82.0778, -75.7732] grid=TRUE/TRUE
        y: continuous identity aes=y data=[35.8155, 36.5896] grid=TRUE/TRUE
      model axis-y-1 (no meta)
      model axis-x-3 (no meta)
      model legend (no meta)
      lint scales: fill(3)

# case 57: container=hconcat facet=none legend=collect sec=none coord=flip marginal=none inset=none xlab=short page=normal titles=none interact=none anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=hconcat facet=none legend=collect sec=none coord=flip marginal=none inset=none xlab=short page=normal titles=none interact=none anim=none
      legend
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
      text legend: cyl_f | 4 | 6 | 8
      text cell-1-axis-title-y: wt
      text cell-1-axis-title-x: mpg
      text cell-2-axis-title-y: hp
      text cell-2-axis-title-x: qsec
      model legend (no meta)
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
      lint scales: cell-1 color(3); cell-2 color(3)
      lint legends: legend(3)

# case 58: container=fallback facet=none legend=collect sec=none coord=sf marginal=none inset=none xlab=short page=normal titles=none interact=none anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=fallback facet=none legend=collect sec=none coord=sf marginal=none inset=none xlab=short page=normal titles=none interact=none anim=none
      warning: Not enough width for the panels: left out the cell y-axis titles and cell y tick labels (with their ticks).
      ! The panels still have almost no room.
      i Make the plot (or its composition cell) wider to keep them.
      cell-1-plot
        cell-1-plot-background
        cell-1-panel-area
          cell-1-panel-1-1 {layer-1-sf-g1, layer-1-sf-g2, layer-1-sf-g3}
          cell-1-axis-y-1
          cell-1-axis-x-3
          cell-1-axis-title-y
          cell-1-axis-title-x
      cell-2-plot
        cell-2-plot-background
        cell-2-panel-area
          cell-2-panel-1-1 {layer-1-sf-g4}
          cell-2-panel-1-2 {layer-1-sf-g5}
          cell-2-panel-2-1 {layer-1-sf-g6}
          cell-2-axis-x-3
          cell-2-axis-x-5
          cell-2-strip-1-1
          cell-2-strip-1-2
          cell-2-strip-2-1
          cell-2-axis-title-x
      legend
      pan: cell-1-panel-1-1, cell-2-panel-1-1, cell-2-panel-1-2, cell-2-panel-2-1
      text cell-1-panel-1-1: 82°W | 81°W | 80°W | 79°W | 78°W | 77°W | 76°W | 35.8°N | 36°N | 36.2°N | 36.4°N | 36.6°N
      text cell-1-axis-title-y: y
      text cell-1-axis-title-x: x
      text cell-2-panel-1-1: 82°W | 81°W | 80°W | 79°W | 78°W | 77°W | 76°W | 35.8°N | 36°N | 36.2°N | 36.4°N | 36.6°N
      text cell-2-panel-1-2: 82°W | 81°W | 80°W | 79°W | 78°W | 77°W | 76°W | 35.8°N | 36°N | 36.2°N | 36.4°N | 36.6°N
      text cell-2-panel-2-1: 82°W | 81°W | 80°W | 79°W | 78°W | 77°W | 76°W | 35.8°N | 36°N | 36.2°N | 36.4°N | 36.6°N
      text cell-2-strip-1-1: a
      text cell-2-strip-1-2: b
      text cell-2-strip-2-1: c
      text cell-2-axis-title-x: x
      text legend: grp | a | b | c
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
      model cell-2-panel-1-2 cell=cell-2 cartesian=TRUE
        x: continuous identity aes=x data=[-82.0778, -75.7732] grid=TRUE/TRUE
        y: continuous identity aes=y data=[35.8155, 36.5896] grid=TRUE/TRUE
      model cell-2-panel-2-1 cell=cell-2 cartesian=TRUE
        x: continuous identity aes=x data=[-82.0778, -75.7732] grid=TRUE/TRUE
        y: continuous identity aes=y data=[35.8155, 36.5896] grid=TRUE/TRUE
      model cell-2-axis-x-3 (no meta)
      model cell-2-axis-x-5 (no meta)
      model cell-2-strip-1-1 (no meta)
      model cell-2-strip-1-2 (no meta)
      model cell-2-strip-2-1 (no meta)
      model legend (no meta)
      lint scales: cell-1 fill(3); cell-2 fill(3)
      lint legends: legend(3)

# case 59: container=nested facet=none legend=nested_collect sec=none coord=flip marginal=none inset=none xlab=short page=normal titles=none interact=none anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=nested facet=none legend=nested_collect sec=none coord=flip marginal=none inset=none xlab=short page=normal titles=none interact=none anim=none
      comp-1-legend
      cell-1-panel-1-1 {layer-1-point-g1, layer-1-point-g2, layer-1-point-g3}
      cell-1-axis-y-4
      cell-1-axis-x-3
      cell-1-axis-title-y
      cell-1-axis-title-x
      cell-2-panel-1-1 {layer-1-point-g4, layer-1-point-g5, layer-1-point-g6}
      cell-2-axis-y-12
      cell-2-axis-x-3
      cell-2-axis-title-y
      cell-2-axis-title-x
      comp-2-legend
      cell-3-panel-1-1 {layer-1-point-g7, layer-1-point-g8, layer-1-point-g9}
      cell-3-axis-y-4
      cell-3-axis-x-3
      cell-3-axis-title-y
      cell-3-axis-title-x
      cell-4-panel-1-1 {layer-1-point-g10, layer-1-point-g11, layer-1-point-g12}
      cell-4-axis-y-12
      cell-4-axis-x-3
      cell-4-axis-title-y
      cell-4-axis-title-x
      pan: cell-1-panel-1-1, cell-2-panel-1-1, cell-3-panel-1-1, cell-4-panel-1-1
      text comp-1-legend: cyl_f | 4 | 6 | 8
      text cell-1-axis-title-y: wt
      text cell-1-axis-title-x: mpg
      text cell-2-axis-title-y: hp
      text cell-2-axis-title-x: qsec
      text comp-2-legend: cyl_f | 4 | 6 | 8
      text cell-3-axis-title-y: disp
      text cell-3-axis-title-x: drat
      text cell-4-axis-title-y: qsec
      text cell-4-axis-title-x: hp
      model comp-1-legend (no meta)
      model cell-1-panel-1-1 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
        y: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
      model cell-1-axis-y-4 (no meta)
      model cell-1-axis-x-3 (no meta)
      model cell-2-panel-1-1 cell=cell-2 cartesian=TRUE
        x: continuous identity aes=y data=[14.5, 22.9] grid=TRUE/TRUE
        y: continuous identity aes=x data=[52, 335] grid=TRUE/TRUE
      model cell-2-axis-y-12 (no meta)
      model cell-2-axis-x-3 (no meta)
      model comp-2-legend (no meta)
      model cell-3-panel-1-1 cell=cell-3 cartesian=TRUE
        x: continuous identity aes=y data=[2.76, 4.93] grid=TRUE/TRUE
        y: continuous identity aes=x data=[71.1, 472] grid=TRUE/TRUE
      model cell-3-axis-y-4 (no meta)
      model cell-3-axis-x-3 (no meta)
      model cell-4-panel-1-1 cell=cell-4 cartesian=TRUE
        x: continuous identity aes=y data=[52, 335] grid=TRUE/TRUE
        y: continuous identity aes=x data=[14.5, 22.9] grid=TRUE/TRUE
      model cell-4-axis-y-12 (no meta)
      model cell-4-axis-x-3 (no meta)
      lint scales: cell-1 color(3); cell-2 color(3); cell-3 color(3); cell-4 color(3)
      lint legends: comp-1-legend(3) comp-2-legend(3)

# case 60: container=nested facet=none legend=nested_collect sec=none coord=polar marginal=none inset=none xlab=short page=normal titles=none interact=none anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=nested facet=none legend=nested_collect sec=none coord=polar marginal=none inset=none xlab=short page=normal titles=none interact=none anim=none
      cell-1-plot
        cell-1-plot-background
        cell-1-panel-area
          cell-1-panel-1-1 {layer-1-point-g1, layer-1-point-g2, layer-1-point-g3}
      cell-2-plot
        cell-2-plot-background
        cell-2-panel-area
          cell-2-panel-1-1 {layer-1-point-g4, layer-1-point-g5, layer-1-point-g6}
      comp-1-legend
      cell-3-plot
        cell-3-plot-background
        cell-3-panel-area
          cell-3-panel-1-1 {layer-1-point-g7, layer-1-point-g8, layer-1-point-g9}
      cell-4-plot
        cell-4-plot-background
        cell-4-panel-area
          cell-4-panel-1-1 {layer-1-point-g10, layer-1-point-g11, layer-1-point-g12}
      comp-2-legend
      text cell-1-panel-1-1: 2 | 3 | 4 | 5 | 15 | 20 | 25 | 30
      text cell-2-panel-1-1: 100 | 150 | 200 | 250 | 300 | 15.0 | 17.5 | 20.0 | 22.5
      text comp-1-legend: cyl_f | 4 | 6 | 8
      text cell-3-panel-1-1: 100 | 200 | 300 | 400 | 3.0 | 3.5 | 4.0 | 4.5
      text cell-4-panel-1-1: 15.0 | 17.5 | 20.0 | 22.5 | 100 | 150 | 200 | 250 | 300
      text comp-2-legend: cyl_f | 4 | 6 | 8
      model cell-1-plot-background (no meta)
      model cell-1-panel-1-1 (no meta)
      model cell-2-plot-background (no meta)
      model cell-2-panel-1-1 (no meta)
      model comp-1-legend (no meta)
      model cell-3-plot-background (no meta)
      model cell-3-panel-1-1 (no meta)
      model cell-4-plot-background (no meta)
      model cell-4-panel-1-1 (no meta)
      model comp-2-legend (no meta)
      lint scales: cell-1 color(3); cell-2 color(3); cell-3 color(3); cell-4 color(3)
      lint legends: comp-1-legend(3) comp-2-legend(3)

# case 62: container=single facet=none legend=bottom sec=none coord=cartesian marginal=none inset=none xlab=short page=normal titles=none interact=none anim=states

    Code
      cat(lines, sep = "\n")
    Output
      container=single facet=none legend=bottom sec=none coord=cartesian marginal=none inset=none xlab=short page=normal titles=none interact=none anim=states
      warning: Some keyframes will cut rather than tween.
      * "3 -> 4", "4 -> 5", and "5 -> 3": some marks cannot be matched between the states (an unkeyed decoration that comes and goes, or a line or path whose number of points changes and cannot be morphed), so they switch halfway through instead of moving.
      i Marks are matched by their identity (see `animate()`); one that is only in one state fades in or out.
      -- frame 1
      plot
        plot-background
        panel-area
          panel-1-1 {layer-1-point-g1, layer-1-point-g2, layer-1-point-g3, layer-2-line-g4, layer-2-line-g5, layer-2-line-g6}
          axis-y-1
          axis-x-3
          axis-title-y
          axis-title-x
          legend
      pan: panel-1-1
      text axis-title-y: mpg
      text axis-title-x: wt
      text legend: cyl_f | 4 | 6 | 8
      key <bare> (26)
      -- frame 3
      plot
        plot-background
        panel-area
          panel-1-1 {layer-1-point-g1, layer-1-point-g2, layer-1-point-g3, layer-2-line-g4, layer-2-line-g5, layer-2-line-g6}
          axis-y-1
          axis-x-3
          axis-title-y
          axis-title-x
          legend
      pan: panel-1-1
      text axis-title-y: mpg
      text axis-title-x: wt
      text legend: cyl_f | 4 | 6 | 8
      key <bare> (18)
      -- keyframe first
      model plot-background (no meta)
      model panel-1-1 cartesian=TRUE
        x: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
      model axis-y-1 (no meta)
      model axis-x-3 (no meta)
      model legend (no meta)
      -- keyframe last
      model plot-background (no meta)
      model panel-1-1 cartesian=TRUE
        x: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
      model axis-y-1 (no meta)
      model axis-x-3 (no meta)
      model legend (no meta)
      lint scales: color(3)

# case 63: container=vtable_in_comp facet=none legend=right sec=none coord=cartesian marginal=none inset=none xlab=short page=normal titles=none interact=none anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=vtable_in_comp facet=none legend=right sec=none coord=cartesian marginal=none inset=none xlab=short page=normal titles=none interact=none anim=none
      EXPECTED ERROR: Composition expects <PlotSpec> or <PlotComposition> objects.
      x Argument 2 is a <vellumplot::VTable> object.

# case 64: container=hconcat facet=none legend=right sec=none coord=cartesian marginal=none inset=none xlab=short page=normal titles=none interact=none anim=states

    Code
      cat(lines, sep = "\n")
    Output
      container=hconcat facet=none legend=right sec=none coord=cartesian marginal=none inset=none xlab=short page=normal titles=none interact=none anim=states
      EXPECTED ERROR: `plot` must be a <PlotSpec> from `vplot()`.

# case 65: container=single facet=none legend=right sec=none coord=cartesian marginal=none inset=panel xlab=short page=normal titles=none interact=none anim=states

    Code
      cat(lines, sep = "\n")
    Output
      container=single facet=none legend=right sec=none coord=cartesian marginal=none inset=panel xlab=short page=normal titles=none interact=none anim=states
      EXPECTED ERROR: `plot` must be a <PlotSpec> from `vplot()`.

# case 66: container=as_mark facet=none legend=right sec=none coord=cartesian marginal=none inset=panel xlab=short page=normal titles=none interact=none anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=as_mark facet=none legend=right sec=none coord=cartesian marginal=none inset=panel xlab=short page=normal titles=none interact=none anim=none
      EXPECTED ERROR: `grob` must be a grob, a gtree or a list of grobs, not a <vellumplot::PlotComposition> object.

# case 67: container=single facet=none legend=right sec=x coord=flip marginal=none inset=none xlab=short page=normal titles=none interact=none anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=single facet=none legend=right sec=x coord=flip marginal=none inset=none xlab=short page=normal titles=none interact=none anim=none
      EXPECTED ERROR: A secondary axis is not supported with `coord_flip()`.
      i Secondary axes work with `coord_cartesian()` and `coord_fixed()`.
      i Drop the `sec.axis`, or the coord.

# case 68: container=single facet=none legend=right sec=y coord=polar marginal=none inset=none xlab=short page=normal titles=none interact=none anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=single facet=none legend=right sec=y coord=polar marginal=none inset=none xlab=short page=normal titles=none interact=none anim=none
      EXPECTED ERROR: A secondary axis is not supported with `coord_polar()` or `coord_radial()`.
      i Secondary axes work with `coord_cartesian()` and `coord_fixed()`.
      i Drop the `sec.axis`, or the coord.

# case 69: container=single facet=wrap legend=right sec=none coord=cartesian marginal=density inset=none xlab=short page=normal titles=none interact=none anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=single facet=wrap legend=right sec=none coord=cartesian marginal=density inset=none xlab=short page=normal titles=none interact=none anim=none
      EXPECTED ERROR: `add_marginal()` is not supported with facets (single panel only).

# case 70: container=single facet=none legend=right sec=none coord=polar marginal=density inset=none xlab=short page=normal titles=none interact=none anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=single facet=none legend=right sec=none coord=polar marginal=density inset=none xlab=short page=normal titles=none interact=none anim=none
      EXPECTED ERROR: `add_marginal()` requires the default Cartesian coordinate system (no flip/polar/fixed/sf).

# case 71: container=single facet=none legend=right sec=x coord=cartesian marginal=density inset=none xlab=short page=normal titles=none interact=none anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=single facet=none legend=right sec=x coord=cartesian marginal=density inset=none xlab=short page=normal titles=none interact=none anim=none
      EXPECTED ERROR: A secondary axis is not supported together with `add_marginal()`.

# case 79: container=nested facet=none legend=right sec=x coord=cartesian marginal=none inset=none xlab=long page=normal titles=none interact=none anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=nested facet=none legend=right sec=x coord=cartesian marginal=none inset=none xlab=long page=normal titles=none interact=none anim=none
      cell-1-panel-1-1 {layer-1-point-g1, layer-1-point-g2, layer-1-point-g3}
      cell-1-axis-y-6
      cell-1-axis-x-3
      cell-1-axis-x2-3
      cell-1-axis-title-y
      cell-1-axis-title-x
      cell-1-axis-title-x2
      cell-1-legend
      cell-2-panel-1-1 {layer-1-point-g4, layer-1-point-g5, layer-1-point-g6}
      cell-2-axis-y-16
      cell-2-axis-x-3
      cell-2-axis-x2-3
      cell-2-axis-title-y
      cell-2-axis-title-x
      cell-2-axis-title-x2
      cell-2-legend
      cell-3-panel-1-1 {layer-1-point-g7, layer-1-point-g8, layer-1-point-g9}
      cell-3-axis-y-6
      cell-3-axis-x-3
      cell-3-axis-x2-3
      cell-3-axis-title-y
      cell-3-axis-title-x
      cell-3-axis-title-x2
      cell-3-legend
      cell-4-panel-1-1 {layer-1-point-g10, layer-1-point-g11, layer-1-point-g12}
      cell-4-axis-y-16
      cell-4-axis-x-3
      cell-4-axis-x2-3
      cell-4-axis-title-y
      cell-4-axis-title-x
      cell-4-axis-title-x2
      cell-4-legend
      pan: cell-1-panel-1-1, cell-2-panel-1-1, cell-3-panel-1-1, cell-4-panel-1-1
      text cell-1-axis-title-y: mpg
      text cell-1-axis-title-x: wt
      text cell-1-axis-title-x2: twice
      text cell-1-legend: cyl_f | 4 | 6 | 8
      text cell-2-axis-title-y: qsec
      text cell-2-axis-title-x: hp
      text cell-2-axis-title-x2: twice
      text cell-2-legend: cyl_f | 4 | 6 | 8
      text cell-3-axis-title-y: drat
      text cell-3-axis-title-x: disp
      text cell-3-axis-title-x2: twice
      text cell-3-legend: cyl_f | 4 | 6 | 8
      text cell-4-axis-title-y: hp
      text cell-4-axis-title-x: qsec
      text cell-4-axis-title-x2: twice
      text cell-4-legend: cyl_f | 4 | 6 | 8
      model cell-1-panel-1-1 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
      model cell-1-axis-y-6 (no meta)
      model cell-1-axis-x-3 (no meta)
      model cell-1-axis-x2-3 (no meta)
      model cell-1-legend (no meta)
      model cell-2-panel-1-1 cell=cell-2 cartesian=TRUE
        x: continuous identity aes=x data=[52, 335] grid=TRUE/TRUE
        y: continuous identity aes=y data=[14.5, 22.9] grid=TRUE/TRUE
      model cell-2-axis-y-16 (no meta)
      model cell-2-axis-x-3 (no meta)
      model cell-2-axis-x2-3 (no meta)
      model cell-2-legend (no meta)
      model cell-3-panel-1-1 cell=cell-3 cartesian=TRUE
        x: continuous identity aes=x data=[71.1, 472] grid=TRUE/TRUE
        y: continuous identity aes=y data=[2.76, 4.93] grid=TRUE/TRUE
      model cell-3-axis-y-6 (no meta)
      model cell-3-axis-x-3 (no meta)
      model cell-3-axis-x2-3 (no meta)
      model cell-3-legend (no meta)
      model cell-4-panel-1-1 cell=cell-4 cartesian=TRUE
        x: continuous identity aes=x data=[14.5, 22.9] grid=TRUE/TRUE
        y: continuous identity aes=y data=[52, 335] grid=TRUE/TRUE
      model cell-4-axis-y-16 (no meta)
      model cell-4-axis-x-3 (no meta)
      model cell-4-axis-x2-3 (no meta)
      model cell-4-legend (no meta)
      lint scales: cell-1 color(3); cell-2 color(3); cell-3 color(3); cell-4 color(3)

# case 80: container=hconcat facet=none legend=collect_bottom sec=none coord=cartesian marginal=none inset=none xlab=short page=normal titles=none interact=none anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=hconcat facet=none legend=collect_bottom sec=none coord=cartesian marginal=none inset=none xlab=short page=normal titles=none interact=none anim=none
      legend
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
      text legend: cyl_f | 4 | 6 | 8
      text cell-1-axis-title-y: mpg
      text cell-1-axis-title-x: wt
      text cell-2-axis-title-y: qsec
      text cell-2-axis-title-x: hp
      model legend (no meta)
      model cell-1-panel-1-1 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
      model cell-1-axis-y-4 (no meta)
      model cell-1-axis-x-3 (no meta)
      model cell-2-panel-1-1 cell=cell-2 cartesian=TRUE
        x: continuous identity aes=x data=[52, 335] grid=TRUE/TRUE
        y: continuous identity aes=y data=[14.5, 22.9] grid=TRUE/TRUE
      model cell-2-axis-y-4 (no meta)
      model cell-2-axis-x-8 (no meta)
      lint scales: cell-1 color(3); cell-2 color(3)
      lint legends: legend(3)

# case 81: container=indep facet=none legend=collect_bottom sec=none coord=cartesian marginal=none inset=none xlab=short page=normal titles=none interact=none anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=indep facet=none legend=collect_bottom sec=none coord=cartesian marginal=none inset=none xlab=short page=normal titles=none interact=none anim=none
      legend
      cell-1-plot
        cell-1-plot-background
        cell-1-panel-area
          cell-1-panel-1-1 {layer-1-point-g1, layer-1-point-g2, layer-1-point-g3}
          cell-1-axis-y-1
          cell-1-axis-x-3
          cell-1-axis-title-y
          cell-1-axis-title-x
      cell-2-plot
        cell-2-plot-background
        cell-2-panel-area
          cell-2-panel-1-1 {layer-1-point-g4, layer-1-point-g5, layer-1-point-g6}
          cell-2-axis-y-1
          cell-2-axis-x-3
          cell-2-axis-title-y
          cell-2-axis-title-x
      pan: cell-1-panel-1-1, cell-2-panel-1-1
      text legend: cyl_f | 4 | 6 | 8
      text cell-1-axis-title-y: mpg
      text cell-1-axis-title-x: wt
      text cell-2-axis-title-y: qsec
      text cell-2-axis-title-x: hp
      model legend (no meta)
      model cell-1-plot-background (no meta)
      model cell-1-panel-1-1 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
      model cell-1-axis-y-1 (no meta)
      model cell-1-axis-x-3 (no meta)
      model cell-2-plot-background (no meta)
      model cell-2-panel-1-1 cell=cell-2 cartesian=TRUE
        x: continuous identity aes=x data=[52, 335] grid=TRUE/TRUE
        y: continuous identity aes=y data=[14.5, 22.9] grid=TRUE/TRUE
      model cell-2-axis-y-1 (no meta)
      model cell-2-axis-x-3 (no meta)
      lint scales: cell-1 color(3); cell-2 color(3)
      lint legends: legend(3)

# case 82: container=inset_cell2 facet=none legend=right sec=none coord=cartesian marginal=none inset=none xlab=short page=normal titles=none interact=none anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=inset_cell2 facet=none legend=right sec=none coord=cartesian marginal=none inset=none xlab=short page=normal titles=none interact=none anim=none
      warning: Not enough room for the panels: left out the inset title, inset y-axis title, and inset y tick labels (with their ticks).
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
          cell-2-inset-1
            cell-2-inset-1-plot
              cell-2-inset-1-plot-background
              cell-2-inset-1-panel-area
                cell-2-inset-1-panel-1-1 {layer-1-point-g7}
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
      model cell-2-inset-1-plot-background (no meta)
      model cell-2-inset-1-panel-1-1 cell=cell-2:inset-1 cartesian=TRUE
        x: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
      model cell-2-inset-1-axis-x-3 (no meta)
      meta cell-2:inset-1: join=32
      lint scales: cell-1 color(3); cell-2-inset-1 none; cell-2 color(3)

# case 83: container=mark_in_cell facet=none legend=right sec=none coord=cartesian marginal=none inset=none xlab=short page=normal titles=none interact=none anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=mark_in_cell facet=none legend=right sec=none coord=cartesian marginal=none inset=none xlab=short page=normal titles=none interact=none anim=none
      warning: Not enough height for the panels: left out the mark plot title.
      i Make the plot drawn as a mark taller (its `width` / `height`) to keep them.
      cell-1-panel-1-1 {layer-1-point-g1}
      cell-1-panel-1-1-overlay
        cell-1-mark-1-plot
          cell-1-mark-1-plot-background
          cell-1-mark-1-panel-area
            cell-1-mark-1-panel-1-1 {layer-1-point-g2}
            cell-1-mark-1-axis-y-1
            cell-1-mark-1-axis-x-3
            cell-1-mark-1-axis-title-y
            cell-1-mark-1-axis-title-x
      cell-1-axis-y-4
      cell-1-axis-x-3
      cell-1-axis-title-y
      cell-1-axis-title-x
      cell-2-panel-1-1 {layer-1-point-g3}
      cell-2-panel-1-1-overlay
        cell-2-mark-1-plot
          cell-2-mark-1-plot-background
          cell-2-mark-1-panel-area
            cell-2-mark-1-panel-1-1 {layer-1-point-g4}
            cell-2-mark-1-axis-y-1
            cell-2-mark-1-axis-x-3
            cell-2-mark-1-axis-title-y
            cell-2-mark-1-axis-title-x
      cell-2-axis-y-4
      cell-2-axis-x-8
      cell-2-axis-title-y
      cell-2-axis-title-x
      pan: cell-1-panel-1-1, cell-1-mark-1-panel-1-1, cell-2-panel-1-1, cell-2-mark-1-panel-1-1
      text cell-1-mark-1-axis-title-y: mpg
      text cell-1-mark-1-axis-title-x: wt
      text cell-1-axis-title-y: y
      text cell-1-axis-title-x: x
      text cell-2-mark-1-axis-title-y: mpg
      text cell-2-mark-1-axis-title-x: wt
      text cell-2-axis-title-y: y
      text cell-2-axis-title-x: x
      key cell-1:mark-1 (32)
      key cell-2:mark-1 (32)
      model cell-1-panel-1-1 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=x data=[0, 10] grid=TRUE/TRUE
        y: continuous identity aes=y data=[0, 10] grid=TRUE/TRUE
      model cell-1-mark-1-plot-background (no meta)
      model cell-1-mark-1-panel-1-1 cell=cell-1:mark-1 cartesian=TRUE
        x: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
      model cell-1-mark-1-axis-y-1 (no meta)
      model cell-1-mark-1-axis-x-3 (no meta)
      model cell-1-axis-y-4 (no meta)
      model cell-1-axis-x-3 (no meta)
      model cell-2-panel-1-1 cell=cell-2 cartesian=TRUE
        x: continuous identity aes=x data=[0, 10] grid=TRUE/TRUE
        y: continuous identity aes=y data=[0, 10] grid=TRUE/TRUE
      model cell-2-mark-1-plot-background (no meta)
      model cell-2-mark-1-panel-1-1 cell=cell-2:mark-1 cartesian=TRUE
        x: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
      model cell-2-mark-1-axis-y-1 (no meta)
      model cell-2-mark-1-axis-x-3 (no meta)
      model cell-2-axis-y-4 (no meta)
      model cell-2-axis-x-8 (no meta)
      meta cell-1:mark-1: join=32
      meta cell-2:mark-1: join=32
      lint scales: cell-1 none; cell-2 none

# case 84: container=inset_shared_cond facet=none legend=right sec=none coord=cartesian marginal=none inset=none xlab=short page=normal titles=none interact=selection anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=inset_shared_cond facet=none legend=right sec=none coord=cartesian marginal=none inset=none xlab=short page=normal titles=none interact=selection anim=none
      warning: Not enough width for the panels: left out the inset y-axis title, inset y tick labels (with their ticks), and inset legend.
      i Make the inset wider to keep them.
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
          cell-2-inset-1
            cell-2-inset-1-plot
              cell-2-inset-1-plot-background
              cell-2-inset-1-panel-area
                cell-2-inset-1-panel-1-1 {layer-1-point-g7, layer-1-point-g8, layer-1-point-g9}
                cell-2-inset-1-axis-x-3
                cell-2-inset-1-axis-title-x
      pan: cell-1-panel-1-1, cell-2-panel-1-1, cell-2-inset-1-panel-1-1
      text cell-1-axis-title-y: mpg
      text cell-1-axis-title-x: wt
      text cell-1-legend: cyl_f | 4 | 6 | 8
      text cell-2-axis-title-y: qsec
      text cell-2-axis-title-x: hp
      text cell-2-legend: cyl_f | 4 | 6 | 8
      text cell-2-inset-1-axis-title-x: qsec
      key cell-1:p1-1:l1 (32)
      key cell-2:inset-1:p1-1:l1 (32)
      key cell-2:p1-1:l1 (32)
      key legend:color (6)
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
      model cell-2-inset-1-plot-background (no meta)
      model cell-2-inset-1-panel-1-1 cell=cell-2:inset-1 cartesian=TRUE
        x: continuous identity aes=x data=[14.5, 22.9] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
      model cell-2-inset-1-axis-x-3 (no meta)
      meta cell-1:p1-1:l1: legend=32 cond=32 join=32
      meta cell-2:inset-1:p1-1:l1: legend=32 cond=32 join=32
      meta cell-2:p1-1:l1: legend=32 cond=32 join=32
      meta legend:color: legend_for=6 tooltip=6
      cond: cell-1:pick:color, cell-2:inset-1:pick:color, cell-2:pick:color
      lint scales: cell-1 color(3); cell-2-inset-1 color(3); cell-2 color(3)

# case 85: container=nested_compile facet=none legend=right sec=none coord=cartesian marginal=none inset=none xlab=short page=normal titles=none interact=keys anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=nested_compile facet=none legend=right sec=none coord=cartesian marginal=none inset=none xlab=short page=normal titles=none interact=keys anim=none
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
      key cell-1 (32)
      key cell-2 (32)
      key legend:color (6)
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
      meta cell-1: legend=32 join=32
      meta cell-2: legend=32 join=32
      meta legend:color: legend_for=6 tooltip=6
      lint scales: cell-1 color(3); cell-2 color(3)

# case 86: container=single facet=none legend=right sec=x coord=sf marginal=none inset=none xlab=short page=normal titles=none interact=none anim=none map_sec=kept

    Code
      cat(lines, sep = "\n")
    Output
      container=single facet=none legend=right sec=x coord=sf marginal=none inset=none xlab=short page=normal titles=none interact=none anim=none map_sec=kept
      EXPECTED ERROR: A secondary axis is not supported on a map (`coord_sf()`, or an sf layer).
      i Secondary axes work with `coord_cartesian()` and `coord_fixed()`.
      i Drop the `sec.axis`.

# case 87: container=single facet=none legend=right sec=none coord=cartesian marginal=none inset=none xlab=short page=normal titles=titles interact=none anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=single facet=none legend=right sec=none coord=cartesian marginal=none inset=none xlab=short page=normal titles=titles interact=none anim=none
      plot
        plot-background
        panel-area
          panel-1-1 {layer-1-point-g1, layer-1-point-g2, layer-1-point-g3}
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

# case 88: container=single facet=none legend=right sec=x coord=cartesian marginal=none inset=none xlab=short page=normal titles=none interact=none anim=states

    Code
      cat(lines, sep = "\n")
    Output
      container=single facet=none legend=right sec=x coord=cartesian marginal=none inset=none xlab=short page=normal titles=none interact=none anim=states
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
          axis-x2-3
          axis-title-y
          axis-title-x
          axis-title-x2
          legend
      pan: panel-1-1
      text axis-title-y: mpg
      text axis-title-x: wt
      text axis-title-x2: twice
      text legend: cyl_f | 4 | 6 | 8
      key <bare> (26)
      -- frame 3
      plot
        plot-background
        panel-area
          panel-1-1 {layer-1-point-g1, layer-1-point-g2, layer-1-point-g3, layer-2-line-g4, layer-2-line-g5, layer-2-line-g6}
          axis-y-3
          axis-x-3
          axis-x2-3
          axis-title-y
          axis-title-x
          axis-title-x2
          legend
      pan: panel-1-1
      text axis-title-y: mpg
      text axis-title-x: wt
      text axis-title-x2: twice
      text legend: cyl_f | 4 | 6 | 8
      key <bare> (18)
      -- keyframe first
      model plot-background (no meta)
      model panel-1-1 cartesian=TRUE
        x: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
      model axis-y-3 (no meta)
      model axis-x-3 (no meta)
      model axis-x2-3 (no meta)
      model legend (no meta)
      -- keyframe last
      model plot-background (no meta)
      model panel-1-1 cartesian=TRUE
        x: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
      model axis-y-3 (no meta)
      model axis-x-3 (no meta)
      model axis-x2-3 (no meta)
      model legend (no meta)
      lint scales: color(3)

# case 89: container=single facet=wrap legend=right sec=y coord=cartesian marginal=none inset=none xlab=short page=normal titles=none interact=none anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=single facet=wrap legend=right sec=y coord=cartesian marginal=none inset=none xlab=short page=normal titles=none interact=none anim=none
      plot
        plot-background
        panel-area
          panel-1-1 {layer-1-point-g1, layer-1-point-g2, layer-1-point-g3}
          panel-1-2 {layer-1-point-g4, layer-1-point-g5}
          panel-2-1 {layer-1-point-g6, layer-1-point-g7, layer-1-point-g8}
          axis-y-2
          axis-y-5
          axis-x-3
          axis-x-5
          axis-y2-2
          axis-y2-5
          strip-1-1
          strip-1-2
          strip-2-1
          axis-title-y
          axis-title-x
          legend
      pan: panel-1-1, panel-1-2, panel-2-1
      text strip-1-1: 3
      text strip-1-2: 4
      text strip-2-1: 5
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
      model panel-2-1 cartesian=TRUE
        x: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
      model axis-y-2 (no meta)
      model axis-y-5 (no meta)
      model axis-x-3 (no meta)
      model axis-x-5 (no meta)
      model axis-y2-2 (no meta)
      model axis-y2-5 (no meta)
      model strip-1-1 (no meta)
      model strip-1-2 (no meta)
      model strip-2-1 (no meta)
      model legend (no meta)
      lint scales: color(3)

# case 90: container=fallback facet=none legend=right sec=y coord=cartesian marginal=none inset=none xlab=short page=normal titles=none interact=none anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=fallback facet=none legend=right sec=y coord=cartesian marginal=none inset=none xlab=short page=normal titles=none interact=none anim=none
      cell-1-plot
        cell-1-plot-background
        cell-1-panel-area
          cell-1-panel-1-1 {layer-1-point-g1, layer-1-point-g2, layer-1-point-g3}
          cell-1-axis-y-1
          cell-1-axis-x-3
          cell-1-axis-y2-1
          cell-1-axis-title-y
          cell-1-axis-title-x
          cell-1-legend
      cell-2-plot
        cell-2-plot-background
        cell-2-panel-area
          cell-2-panel-1-1 {layer-1-point-g4, layer-1-point-g5, layer-1-point-g6}
          cell-2-panel-1-2 {layer-1-point-g7, layer-1-point-g8}
          cell-2-panel-2-1 {layer-1-point-g9, layer-1-point-g10, layer-1-point-g11}
          cell-2-axis-y-2
          cell-2-axis-y-5
          cell-2-axis-x-3
          cell-2-axis-x-5
          cell-2-axis-y2-2
          cell-2-axis-y2-5
          cell-2-strip-1-1
          cell-2-strip-1-2
          cell-2-strip-2-1
          cell-2-axis-title-y
          cell-2-axis-title-x
          cell-2-legend
      pan: cell-1-panel-1-1, cell-2-panel-1-1, cell-2-panel-1-2, cell-2-panel-2-1
      text cell-1-axis-title-y: mpg
      text cell-1-axis-title-x: wt
      text cell-1-legend: cyl_f | 4 | 6 | 8
      text cell-2-strip-1-1: 3
      text cell-2-strip-1-2: 4
      text cell-2-strip-2-1: 5
      text cell-2-axis-title-y: qsec
      text cell-2-axis-title-x: hp
      text cell-2-legend: cyl_f | 4 | 6 | 8
      model cell-1-plot-background (no meta)
      model cell-1-panel-1-1 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
      model cell-1-axis-y-1 (no meta)
      model cell-1-axis-x-3 (no meta)
      model cell-1-axis-y2-1 (no meta)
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
      model cell-2-axis-x-3 (no meta)
      model cell-2-axis-x-5 (no meta)
      model cell-2-axis-y2-2 (no meta)
      model cell-2-axis-y2-5 (no meta)
      model cell-2-strip-1-1 (no meta)
      model cell-2-strip-1-2 (no meta)
      model cell-2-strip-2-1 (no meta)
      model cell-2-legend (no meta)
      lint scales: cell-1 color(3); cell-2 color(3)

# case 91: container=indep facet=none legend=right sec=y coord=cartesian marginal=none inset=none xlab=short page=normal titles=none interact=none anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=indep facet=none legend=right sec=y coord=cartesian marginal=none inset=none xlab=short page=normal titles=none interact=none anim=none
      cell-1-plot
        cell-1-plot-background
        cell-1-panel-area
          cell-1-panel-1-1 {layer-1-point-g1, layer-1-point-g2, layer-1-point-g3}
          cell-1-axis-y-1
          cell-1-axis-x-3
          cell-1-axis-y2-1
          cell-1-axis-title-y
          cell-1-axis-title-x
          cell-1-legend
      cell-2-plot
        cell-2-plot-background
        cell-2-panel-area
          cell-2-panel-1-1 {layer-1-point-g4, layer-1-point-g5, layer-1-point-g6}
          cell-2-axis-y-1
          cell-2-axis-x-3
          cell-2-axis-y2-1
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
      model cell-1-axis-y2-1 (no meta)
      model cell-1-legend (no meta)
      model cell-2-plot-background (no meta)
      model cell-2-panel-1-1 cell=cell-2 cartesian=TRUE
        x: continuous identity aes=x data=[52, 335] grid=TRUE/TRUE
        y: continuous identity aes=y data=[14.5, 22.9] grid=TRUE/TRUE
      model cell-2-axis-y-1 (no meta)
      model cell-2-axis-x-3 (no meta)
      model cell-2-axis-y2-1 (no meta)
      model cell-2-legend (no meta)
      lint scales: cell-1 color(3); cell-2 color(3)

# case 92: container=single facet=none legend=none sec=y coord=cartesian marginal=none inset=none xlab=short page=normal titles=none interact=none anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=single facet=none legend=none sec=y coord=cartesian marginal=none inset=none xlab=short page=normal titles=none interact=none anim=none
      plot
        plot-background
        panel-area
          panel-1-1 {layer-1-point-g1, layer-1-point-g2, layer-1-point-g3}
          axis-y-1
          axis-x-3
          axis-y2-1
          axis-title-y
          axis-title-x
      pan: panel-1-1
      text axis-title-y: mpg
      text axis-title-x: wt
      model plot-background (no meta)
      model panel-1-1 cartesian=TRUE
        x: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
      model axis-y-1 (no meta)
      model axis-x-3 (no meta)
      model axis-y2-1 (no meta)
      lint scales: color(3)

# case 93: container=single facet=none legend=right sec=y coord=cartesian marginal=none inset=panel xlab=short page=normal titles=none interact=none anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=single facet=none legend=right sec=y coord=cartesian marginal=none inset=panel xlab=short page=normal titles=none interact=none anim=none
      warning: Not enough height for the panels: left out the inset title.
      i Make the inset taller to keep them.
      cell-1-plot
        cell-1-plot-background
        cell-1-panel-area
          cell-1-panel-1-1 {layer-1-point-g1, layer-1-point-g2, layer-1-point-g3}
          cell-1-axis-y-1
          cell-1-axis-x-3
          cell-1-axis-y2-1
          cell-1-axis-title-y
          cell-1-axis-title-x
          cell-1-legend
          cell-1-inset-1
            cell-1-inset-1-plot
              cell-1-inset-1-plot-background
              cell-1-inset-1-panel-area
                cell-1-inset-1-panel-1-1 {layer-1-bar-g4}
                cell-1-inset-1-axis-y-1
                cell-1-inset-1-axis-x-3
                cell-1-inset-1-axis-title-y
                cell-1-inset-1-axis-title-x
      pan: cell-1-panel-1-1, cell-1-inset-1-panel-1-1
      text cell-1-axis-title-y: mpg
      text cell-1-axis-title-x: wt
      text cell-1-legend: cyl_f | 4 | 6 | 8
      text cell-1-inset-1-axis-title-y: count
      text cell-1-inset-1-axis-title-x: mpg
      model cell-1-plot-background (no meta)
      model cell-1-panel-1-1 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
      model cell-1-axis-y-1 (no meta)
      model cell-1-axis-x-3 (no meta)
      model cell-1-axis-y2-1 (no meta)
      model cell-1-legend (no meta)
      model cell-1-inset-1-plot-background (no meta)
      model cell-1-inset-1-panel-1-1 cell=cell-1:inset-1 cartesian=TRUE
        x: continuous identity aes=x data=[8.72143, 35.5786] grid=TRUE/TRUE
        y: continuous identity aes=y data=[0, 8] grid=TRUE/TRUE
      model cell-1-inset-1-axis-y-1 (no meta)
      model cell-1-inset-1-axis-x-3 (no meta)
      lint scales: cell-1-inset-1 none; (plot) color(3)

# case 94: container=as_mark facet=none legend=right sec=both coord=cartesian marginal=none inset=none xlab=short page=normal titles=none interact=none anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=as_mark facet=none legend=right sec=both coord=cartesian marginal=none inset=none xlab=short page=normal titles=none interact=none anim=none
      plot
        plot-background
        panel-area
          panel-1-1 {layer-1-point-g1}
          panel-1-1-overlay
            mark-1-plot
              mark-1-plot-background
              mark-1-panel-area
                mark-1-panel-1-1 {layer-1-point-g2, layer-1-point-g3, layer-1-point-g4}
                mark-1-axis-y-3
                mark-1-axis-x-3
                mark-1-axis-y2-3
                mark-1-axis-x2-3
                mark-1-axis-title-y
                mark-1-axis-title-x
                mark-1-axis-title-x2
                mark-1-legend
          axis-y-1
          axis-x-3
          axis-title-y
          axis-title-x
      pan: panel-1-1, mark-1-panel-1-1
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
      model mark-1-axis-y-3 (no meta)
      model mark-1-axis-x-3 (no meta)
      model mark-1-axis-y2-3 (no meta)
      model mark-1-axis-x2-3 (no meta)
      model mark-1-legend (no meta)
      model axis-y-1 (no meta)
      model axis-x-3 (no meta)
      lint scales: none

# case 95: container=facet_mismatch facet=wrap legend=right sec=none coord=cartesian marginal=none inset=none xlab=short page=normal titles=none interact=none anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=facet_mismatch facet=wrap legend=right sec=none coord=cartesian marginal=none inset=none xlab=short page=normal titles=none interact=none anim=none
      cell-1-plot
        cell-1-plot-background
        cell-1-panel-area
          cell-1-panel-1-1 {layer-1-point-g1, layer-1-point-g2, layer-1-point-g3}
          cell-1-panel-1-2 {layer-1-point-g4, layer-1-point-g5}
          cell-1-panel-2-1 {layer-1-point-g6, layer-1-point-g7, layer-1-point-g8}
          cell-1-axis-y-2
          cell-1-axis-y-5
          cell-1-axis-x-3
          cell-1-axis-x-5
          cell-1-strip-1-1
          cell-1-strip-1-2
          cell-1-strip-2-1
          cell-1-axis-title-y
          cell-1-axis-title-x
          cell-1-legend
      cell-2-plot
        cell-2-plot-background
        cell-2-panel-area
          cell-2-panel-1-1 {layer-1-point-g9, layer-1-point-g10, layer-1-point-g11}
          cell-2-axis-y-1
          cell-2-axis-x-3
          cell-2-axis-title-y
          cell-2-axis-title-x
          cell-2-legend
      pan: cell-1-panel-1-1, cell-1-panel-1-2, cell-1-panel-2-1, cell-2-panel-1-1
      text cell-1-strip-1-1: 3
      text cell-1-strip-1-2: 4
      text cell-1-strip-2-1: 5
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
      model cell-1-panel-1-2 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
      model cell-1-panel-2-1 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
      model cell-1-axis-y-2 (no meta)
      model cell-1-axis-y-5 (no meta)
      model cell-1-axis-x-3 (no meta)
      model cell-1-axis-x-5 (no meta)
      model cell-1-strip-1-1 (no meta)
      model cell-1-strip-1-2 (no meta)
      model cell-1-strip-2-1 (no meta)
      model cell-1-legend (no meta)
      model cell-2-plot-background (no meta)
      model cell-2-panel-1-1 cell=cell-2 cartesian=TRUE
        x: continuous identity aes=x data=[52, 335] grid=TRUE/TRUE
        y: continuous identity aes=y data=[14.5, 22.9] grid=TRUE/TRUE
      model cell-2-axis-y-1 (no meta)
      model cell-2-axis-x-3 (no meta)
      model cell-2-legend (no meta)
      lint scales: cell-1 color(3); cell-2 color(3)

# case 100: container=rotated_labels facet=none legend=right sec=none coord=cartesian marginal=none inset=none xlab=short page=normal titles=none interact=none anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=rotated_labels facet=none legend=right sec=none coord=cartesian marginal=none inset=none xlab=short page=normal titles=none interact=none anim=none
      plot
        plot-background
        panel-area
          panel-1-1 {layer-1-bar-g1}
          axis-y-1
          axis-x-3
          axis-title-y
          axis-title-x
      pan: panel-1-1
      text axis-title-y: v
      text axis-title-x: Category
      model plot-background (no meta)
      model panel-1-1 cartesian=TRUE
        x: discrete identity aes=x levels=[Pneu mono ultra a volcano sis, Pneu mono ultra b volcano sis, Pneu mono ultra c volcano sis, Pneu mono ultra d volcano sis, Pneu mono ultra e volcano sis, Pneu mono ultra f volcano sis, Pneu mono ultra g volcano sis, Pneu mono ultra h volcano sis] data=[1, 8] grid=TRUE/FALSE
        y: continuous identity aes=y data=[0, 8] grid=TRUE/TRUE
      model axis-y-1 (no meta)
      model axis-x-3 (no meta)
      lint scales: none

# case 101: container=legend_rows facet=none legend=right sec=none coord=cartesian marginal=none inset=none xlab=short page=normal titles=none interact=none anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=legend_rows facet=none legend=right sec=none coord=cartesian marginal=none inset=none xlab=short page=normal titles=none interact=none anim=none
      legend
      cell-1-panel-1-1 {layer-1-point-g1, layer-1-point-g2, layer-1-point-g3, layer-1-point-g4, layer-1-point-g5, layer-1-point-g6, layer-1-point-g7, layer-1-point-g8}
      cell-1-axis-y-4
      cell-1-axis-x-3
      cell-1-axis-title-y
      cell-1-axis-title-x
      cell-2-panel-1-1 {layer-1-point-g9, layer-1-point-g10, layer-1-point-g11, layer-1-point-g12, layer-1-point-g13, layer-1-point-g14, layer-1-point-g15, layer-1-point-g16}
      cell-2-axis-y-4
      cell-2-axis-x-8
      cell-2-axis-title-y
      cell-2-axis-title-x
      cell-3-panel-1-1 {layer-1-point-g17, layer-1-point-g18, layer-1-point-g19, layer-1-point-g20, layer-1-point-g21, layer-1-point-g22, layer-1-point-g23, layer-1-point-g24}
      cell-3-axis-y-4
      cell-3-axis-x-13
      cell-3-axis-title-y
      cell-3-axis-title-x
      pan: cell-1-panel-1-1, cell-2-panel-1-1, cell-3-panel-1-1
      text legend: f | a1 | a2 | a3 | a4 | a5 | a6 | a7 | a8 | f | b1 | b2 | b3 | b4 | b5 | b6 | b7 | b8 | f | c1 | c2 | c3 | c4 | c5 | c6 | c7 | c8
      text cell-1-axis-title-y: y
      text cell-1-axis-title-x: x
      text cell-2-axis-title-y: y
      text cell-2-axis-title-x: x
      text cell-3-axis-title-y: y
      text cell-3-axis-title-x: x
      model legend (no meta)
      model cell-1-panel-1-1 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=x data=[1, 8] grid=TRUE/TRUE
        y: continuous identity aes=y data=[1, 8] grid=TRUE/TRUE
      model cell-1-axis-y-4 (no meta)
      model cell-1-axis-x-3 (no meta)
      model cell-2-panel-1-1 cell=cell-2 cartesian=TRUE
        x: continuous identity aes=x data=[1, 8] grid=TRUE/TRUE
        y: continuous identity aes=y data=[1, 8] grid=TRUE/TRUE
      model cell-2-axis-y-4 (no meta)
      model cell-2-axis-x-8 (no meta)
      model cell-3-panel-1-1 cell=cell-3 cartesian=TRUE
        x: continuous identity aes=x data=[1, 8] grid=TRUE/TRUE
        y: continuous identity aes=y data=[1, 8] grid=TRUE/TRUE
      model cell-3-axis-y-4 (no meta)
      model cell-3-axis-x-13 (no meta)
      lint scales: cell-1 color(8); cell-2 color(8); cell-3 color(8)
      lint legends: legend(8+8+8)

# case 102: container=legend_rows_indep facet=none legend=right sec=none coord=cartesian marginal=none inset=none xlab=short page=normal titles=none interact=none anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=legend_rows_indep facet=none legend=right sec=none coord=cartesian marginal=none inset=none xlab=short page=normal titles=none interact=none anim=none
      legend
      cell-1-plot
        cell-1-plot-background
        cell-1-panel-area
          cell-1-panel-1-1 {layer-1-point-g1, layer-1-point-g2, layer-1-point-g3, layer-1-point-g4, layer-1-point-g5, layer-1-point-g6, layer-1-point-g7, layer-1-point-g8}
          cell-1-axis-y-1
          cell-1-axis-x-3
          cell-1-axis-title-y
          cell-1-axis-title-x
      cell-2-plot
        cell-2-plot-background
        cell-2-panel-area
          cell-2-panel-1-1 {layer-1-point-g9, layer-1-point-g10, layer-1-point-g11, layer-1-point-g12, layer-1-point-g13, layer-1-point-g14, layer-1-point-g15, layer-1-point-g16}
          cell-2-axis-y-1
          cell-2-axis-x-3
          cell-2-axis-title-y
          cell-2-axis-title-x
      cell-3-plot
        cell-3-plot-background
        cell-3-panel-area
          cell-3-panel-1-1 {layer-1-point-g17, layer-1-point-g18, layer-1-point-g19, layer-1-point-g20, layer-1-point-g21, layer-1-point-g22, layer-1-point-g23, layer-1-point-g24}
          cell-3-axis-y-1
          cell-3-axis-x-3
          cell-3-axis-title-y
          cell-3-axis-title-x
      pan: cell-1-panel-1-1, cell-2-panel-1-1, cell-3-panel-1-1
      text legend: f | a1 | a2 | a3 | a4 | a5 | a6 | a7 | a8 | f | b1 | b2 | b3 | b4 | b5 | b6 | b7 | b8 | f | c1 | c2 | c3 | c4 | c5 | c6 | c7 | c8
      text cell-1-axis-title-y: y
      text cell-1-axis-title-x: x
      text cell-2-axis-title-y: y
      text cell-2-axis-title-x: x
      text cell-3-axis-title-y: y
      text cell-3-axis-title-x: x
      model legend (no meta)
      model cell-1-plot-background (no meta)
      model cell-1-panel-1-1 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=x data=[1, 8] grid=TRUE/TRUE
        y: continuous identity aes=y data=[1, 8] grid=TRUE/TRUE
      model cell-1-axis-y-1 (no meta)
      model cell-1-axis-x-3 (no meta)
      model cell-2-plot-background (no meta)
      model cell-2-panel-1-1 cell=cell-2 cartesian=TRUE
        x: continuous identity aes=x data=[1, 8] grid=TRUE/TRUE
        y: continuous identity aes=y data=[1, 8] grid=TRUE/TRUE
      model cell-2-axis-y-1 (no meta)
      model cell-2-axis-x-3 (no meta)
      model cell-3-plot-background (no meta)
      model cell-3-panel-1-1 cell=cell-3 cartesian=TRUE
        x: continuous identity aes=x data=[1, 8] grid=TRUE/TRUE
        y: continuous identity aes=y data=[1, 8] grid=TRUE/TRUE
      model cell-3-axis-y-1 (no meta)
      model cell-3-axis-x-3 (no meta)
      lint scales: cell-1 color(8); cell-2 color(8); cell-3 color(8)
      lint legends: legend(8+8+8)

