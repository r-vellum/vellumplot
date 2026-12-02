# case 02: container=single facet=wrap legend=right sec=x coord=fixed marginal=none inset=panel xlab=long page=mid titles=titles interact=keys anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=single facet=wrap legend=right sec=x coord=fixed marginal=none inset=panel xlab=long page=mid titles=titles interact=keys anim=none
      known wrong: VP-237: thinned x labels collide with neighbouring panels or cells
      known wrong: VP-238: the inset (title and x title) is not laid out on its box
      known wrong: VP-249: secondary x labels never thin
      known wrong: VP-254: a composition carries no lint scales
      warning: Not enough height for the panels: left out the cell captions, cell subtitles, cell titles, cell secondary x axes, cell x-axis titles, and cell x tick labels.
      i Make the plot (or its composition cell) taller to keep them.
      cell-1-plot
        cell-1-plot-background
        cell-1-panel-area
          cell-1-panel-1-1 {layer-1-point-g1, layer-1-point-g2, layer-1-point-g3}
          cell-1-panel-1-2 {layer-1-point-g4, layer-1-point-g5}
          cell-1-panel-2-1 {layer-1-point-g6, layer-1-point-g7, layer-1-point-g8}
          cell-1-axis-y-2
          cell-1-axis-y-5
          cell-1-strip-1-1
          cell-1-strip-1-2
          cell-1-strip-2-1
          cell-1-axis-title-y
          cell-1-legend
          cell-1-inset-1
            cell-1-inset-1-plot
              cell-1-inset-1-plot-background
              cell-1-inset-1-panel-area
                cell-1-inset-1-panel-1-1 {layer-1-bar-g9}
                cell-1-inset-1-axis-y-2
                cell-1-inset-1-axis-x-3
                cell-1-inset-1-axis-title-y
                cell-1-inset-1-axis-title-x
      pan: cell-1-panel-1-1, cell-1-panel-1-2, cell-1-panel-2-1, cell-1-inset-1-panel-1-1
      text cell-1-strip-1-1: 3
      text cell-1-strip-1-2: 4
      text cell-1-strip-2-1: 5
      text cell-1-axis-title-y: mpg
      text cell-1-legend: cyl_f | 4 | 6 | 8
      text cell-1-inset-1-axis-title-y: count
      text cell-1-inset-1-axis-title-x: mpg
      text cell-1-inset-1-panel-area: Inset
      key cell-1 (32)
      key legend:color (3)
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
      model cell-1-strip-1-1 (no meta)
      model cell-1-strip-1-2 (no meta)
      model cell-1-strip-2-1 (no meta)
      model cell-1-legend (no meta)
      model cell-1-inset-1-plot-background (no meta)
      model cell-1-inset-1-panel-1-1 cell=cell-1:inset-1 cartesian=TRUE
        x: continuous identity aes=x data=[8.72143, 35.5786] grid=TRUE/TRUE
        y: continuous identity aes=y data=[0, 8] grid=TRUE/TRUE
      meta cell-1: legend=32 join=32
      meta legend:color: legend_for=3 tooltip=3
      lint scales: none

# case 03: container=single facet=grid legend=bottom sec=y coord=sf marginal=none inset=plot xlab=short page=short titles=tags interact=selection anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=single facet=grid legend=bottom sec=y coord=sf marginal=none inset=plot xlab=short page=short titles=tags interact=selection anim=none
      note: secondary axes left out: a map rejects them (VP-259)
      known wrong: VP-238: the inset (title and x title) is not laid out on its box
      known wrong: VP-239: a bottom legend is never dropped on a short page
      known wrong: VP-254: a composition carries no lint scales
      warning: Not enough height for the panels: left out the cell x-axis titles and cell x tick labels.
      ! The panels still have almost no room.
      i Make the plot (or its composition cell) taller to keep them.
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
          cell-1-legend
          cell-1-inset-1
            cell-1-inset-1-plot
              cell-1-inset-1-plot-background
              cell-1-inset-1-panel-area
                cell-1-inset-1-panel-1-1 {layer-1-bar-g25}
                cell-1-inset-1-axis-y-2
                cell-1-inset-1-axis-x-3
                cell-1-inset-1-axis-title-y
                cell-1-inset-1-axis-title-x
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
      text cell-1-legend: grp | a | b | c
      text cell-1-panel-area: A
      text cell-1-inset-1-axis-title-y: count
      text cell-1-inset-1-axis-title-x: mpg
      text cell-1-inset-1-panel-area: Inset
      key cell-1:p1-1:l1 (4)
      key cell-1:p1-2:l1 (4)
      key cell-1:p1-3:l1 (4)
      key cell-1:p2-1:l1 (4)
      key cell-1:p2-2:l1 (4)
      key cell-1:p2-3:l1 (4)
      key legend:color (3)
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
      model cell-1-legend (no meta)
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
      meta legend:color: legend_for=3 tooltip=3
      cond: pick:fill
      lint scales: none

# case 04: container=hconcat facet=none legend=right sec=y coord=cartesian marginal=none inset=none xlab=long page=narrow titles=tags interact=tooltip anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=hconcat facet=none legend=right sec=y coord=cartesian marginal=none inset=none xlab=long page=narrow titles=tags interact=tooltip anim=none
      known wrong: VP-237: thinned x labels collide with neighbouring panels or cells
      known wrong: VP-239: a too-narrow page is not handled
      known wrong: VP-254: a composition carries no lint scales
      cell-1-panel-1-1 {layer-1-point-g1, layer-1-point-g2, layer-1-point-g3}
      cell-1-axis-y-5
      cell-1-axis-x-3
      cell-1-axis-y2-5
      cell-1-axis-title-y
      cell-1-axis-title-x
      cell-1-legend
      cell-2-panel-1-1 {layer-1-point-g4, layer-1-point-g5, layer-1-point-g6}
      cell-2-axis-y-5
      cell-2-axis-x-10
      cell-2-axis-y2-5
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
      text <root>: A | B
      key cell-1:p1-1:l1 (32)
      key cell-2:p1-1:l1 (32)
      key legend:color (6)
      model cell-1-panel-1-1 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
      model cell-1-legend (no meta)
      model cell-2-panel-1-1 cell=cell-2 cartesian=TRUE
        x: continuous identity aes=x data=[52, 335] grid=TRUE/TRUE
        y: continuous identity aes=y data=[14.5, 22.9] grid=TRUE/TRUE
      model cell-2-legend (no meta)
      meta cell-1:p1-1:l1: tooltip=32 legend=32 join=32
      meta cell-2:p1-1:l1: tooltip=32 legend=32 join=32
      meta legend:color: tooltip=6 legend_for=6
      lint scales: none

# case 05: container=vconcat facet=none legend=bottom sec=x coord=cartesian marginal=none inset=none xlab=short page=mid titles=titles interact=selection anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=vconcat facet=none legend=bottom sec=x coord=cartesian marginal=none inset=none xlab=short page=mid titles=titles interact=selection anim=none
      known wrong: VP-239: a bottom legend is never dropped on a short page
      known wrong: VP-254: a composition carries no lint scales
      warning: Not enough height for the panels: left out the figure caption, figure subtitle, figure title, cell secondary x axes, cell x-axis titles, and cell x tick labels.
      ! The panels still have almost no room.
      i Make the plot (or its composition cell) taller to keep them.
      cell-1-panel-1-1 {layer-1-point-g1, layer-1-point-g2, layer-1-point-g3}
      cell-1-axis-y-4
      cell-1-axis-title-y
      cell-1-legend
      cell-2-panel-1-1 {layer-1-point-g4, layer-1-point-g5, layer-1-point-g6}
      cell-2-axis-y-13
      cell-2-axis-title-y
      cell-2-legend
      pan: cell-1-panel-1-1, cell-2-panel-1-1
      text cell-1-axis-title-y: mpg
      text cell-1-legend: cyl_f | 4 | 6 | 8
      text cell-2-axis-title-y: qsec
      text cell-2-legend: cyl_f | 4 | 6 | 8
      key cell-1:p1-1:l1 (32)
      key cell-2:p1-1:l1 (32)
      key legend:color (6)
      model cell-1-panel-1-1 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
      model cell-1-legend (no meta)
      model cell-2-panel-1-1 cell=cell-2 cartesian=TRUE
        x: continuous identity aes=x data=[52, 335] grid=TRUE/TRUE
        y: continuous identity aes=y data=[14.5, 22.9] grid=TRUE/TRUE
      model cell-2-legend (no meta)
      meta cell-1:p1-1:l1: legend=32 cond=32 join=32
      meta cell-2:p1-1:l1: legend=32 cond=32 join=32
      meta legend:color: legend_for=6 tooltip=6
      cond: cell-1:pick:color, cell-2:pick:color
      lint scales: none

# case 06: container=fallback facet=none legend=inside sec=both coord=fixed marginal=none inset=plot xlab=short page=narrow titles=none interact=keys anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=fallback facet=none legend=inside sec=both coord=fixed marginal=none inset=plot xlab=short page=narrow titles=none interact=keys anim=none
      known wrong: VP-238: the inset (title and x title) is not laid out on its box
      known wrong: VP-239: a too-narrow page is not handled
      known wrong: VP-254: a composition carries no lint scales
      cell-1-plot
        cell-1-plot-background
        cell-1-panel-area
          cell-1-panel-1-1 {layer-1-point-g1, layer-1-point-g2, layer-1-point-g3}
          cell-1-axis-y-3
          cell-1-axis-x-3
          cell-1-axis-y2-3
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
                cell-1-inset-1-panel-1-1 {layer-1-bar-g4}
                cell-1-inset-1-axis-y-2
                cell-1-inset-1-axis-x-3
                cell-1-inset-1-axis-title-y
                cell-1-inset-1-axis-title-x
      cell-2-plot
        cell-2-plot-background
        cell-2-panel-area
          cell-2-panel-1-1 {layer-1-point-g5, layer-1-point-g6, layer-1-point-g7}
          cell-2-panel-1-2 {layer-1-point-g8, layer-1-point-g9}
          cell-2-panel-2-1 {layer-1-point-g10, layer-1-point-g11, layer-1-point-g12}
          cell-2-axis-y-4
          cell-2-axis-y-7
          cell-2-axis-x-3
          cell-2-axis-x-5
          cell-2-axis-y2-4
          cell-2-axis-y2-7
          cell-2-axis-x2-3
          cell-2-axis-x2-5
          cell-2-strip-1-1
          cell-2-strip-1-2
          cell-2-strip-2-1
          cell-2-axis-title-y
          cell-2-axis-title-x
          cell-2-axis-title-x2
          cell-2-legend-inside-anchor
            cell-2-legend
      pan: cell-1-panel-1-1, cell-1-inset-1-panel-1-1, cell-2-panel-1-1, cell-2-panel-1-2, cell-2-panel-2-1
      text cell-1-axis-title-y: mpg
      text cell-1-axis-title-x: wt
      text cell-1-axis-title-x2: twice
      text cell-1-legend: cyl_f | 4 | 6 | 8
      text cell-1-inset-1-axis-title-y: count
      text cell-1-inset-1-axis-title-x: mpg
      text cell-1-inset-1-panel-area: Inset
      text cell-2-strip-1-1: 3
      text cell-2-strip-1-2: 4
      text cell-2-strip-2-1: 5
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
      model cell-2-strip-1-1 (no meta)
      model cell-2-strip-1-2 (no meta)
      model cell-2-strip-2-1 (no meta)
      model cell-2-legend (no meta)
      meta cell-1: legend=32 join=32
      meta cell-2: legend=32 join=32
      meta legend:color: legend_for=6 tooltip=6
      lint scales: none

# case 08: container=fallback facet=grid legend=right sec=none coord=flip marginal=none inset=none xlab=long page=short titles=titles interact=none anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=fallback facet=grid legend=right sec=none coord=flip marginal=none inset=none xlab=long page=short titles=titles interact=none anim=none
      known wrong: VP-237: thinned x labels collide with neighbouring panels or cells
      known wrong: VP-240: the independent layout drops cell rows before the figure title
      known wrong: VP-254: a composition carries no lint scales
      warning: Not enough height for the panels: left out the figure caption, cell horizontal axis titles, and cell horizontal tick labels.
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
          cell-1-axis-y-2
          cell-1-axis-y-4
          cell-1-strip-col-1
          cell-1-strip-col-2
          cell-1-strip-col-3
          cell-1-strip-row-1
          cell-1-strip-row-2
          cell-1-axis-title-y
          cell-1-legend
      cell-2-plot
        cell-2-plot-background
        cell-2-panel-area
          cell-2-panel-1-1 {layer-1-point-g11, layer-1-point-g12, layer-1-point-g13}
          cell-2-panel-1-2 {layer-1-point-g14, layer-1-point-g15}
          cell-2-panel-2-1 {layer-1-point-g16, layer-1-point-g17, layer-1-point-g18}
          cell-2-axis-y-2
          cell-2-axis-y-5
          cell-2-strip-1-1
          cell-2-strip-1-2
          cell-2-strip-2-1
          cell-2-axis-title-y
          cell-2-legend
      pan: cell-1-panel-1-1, cell-1-panel-1-2, cell-1-panel-1-3, cell-1-panel-2-1, cell-1-panel-2-2, cell-1-panel-2-3, cell-2-panel-1-1, cell-2-panel-1-2, cell-2-panel-2-1
      text <root>: A title | A subtitle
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
      model cell-2-plot-background (no meta)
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
      lint scales: none

# case 09: container=indep facet=none legend=collect sec=none coord=polar marginal=none inset=panel xlab=short page=short titles=tags interact=tooltip anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=indep facet=none legend=collect sec=none coord=polar marginal=none inset=panel xlab=short page=short titles=tags interact=tooltip anim=none
      known wrong: VP-238: the inset (title and x title) is not laid out on its box
      known wrong: VP-240: the independent layout drops cell rows before the figure title
      known wrong: VP-254: a composition carries no lint scales
      legend
      cell-1-plot
        cell-1-plot-background
        cell-1-panel-area
          cell-1-panel-1-1 {layer-1-point-g1, layer-1-point-g2, layer-1-point-g3}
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
          cell-2-panel-1-1 {layer-1-point-g5, layer-1-point-g6, layer-1-point-g7}
      pan: cell-1-inset-1-panel-1-1
      text legend: cyl_f | 4 | 6 | 8
      text <root>: A | B
      text cell-1-panel-1-1: 2 | 3 | 4 | 5 | 15 | 20 | 25 | 30
      text cell-1-inset-1-axis-title-y: count
      text cell-1-inset-1-axis-title-x: mpg
      text cell-1-inset-1-panel-area: Inset
      text cell-2-panel-1-1: 100 | 150 | 200 | 250 | 300 | 15.0 | 17.5 | 20.0 | 22.5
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
      lint scales: none

# case 12: container=nested facet=none legend=nested_collect sec=none coord=sf marginal=none inset=none xlab=short page=mid titles=none interact=tooltip anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=nested facet=none legend=nested_collect sec=none coord=sf marginal=none inset=none xlab=short page=mid titles=none interact=tooltip anim=none
      known wrong: VP-240: the independent layout drops cell rows before the figure title
      known wrong: VP-254: a composition carries no lint scales
      warning: Not enough height for the panels: left out the cell x-axis titles and cell x tick labels.
      i Make the plot (or its composition cell) taller to keep them.
      comp-1-legend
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
      comp-2-legend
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
      pan: cell-1-panel-1-1, cell-2-panel-1-1, cell-3-panel-1-1, cell-4-panel-1-1
      text comp-1-legend: grp | a | b | c
      text cell-1-panel-1-1: 82°W | 81°W | 80°W | 79°W | 78°W | 77°W | 76°W | 35.8°N | 36°N | 36.2°N | 36.4°N | 36.6°N
      text cell-1-axis-title-y: y
      text cell-2-panel-1-1: 82°W | 81°W | 80°W | 79°W | 78°W | 77°W | 76°W | 35.8°N | 36°N | 36.2°N | 36.4°N | 36.6°N
      text cell-2-axis-title-y: y
      text comp-2-legend: grp | a | b | c
      text cell-3-panel-1-1: 82°W | 81°W | 80°W | 79°W | 78°W | 77°W | 76°W | 35.8°N | 36°N | 36.2°N | 36.4°N | 36.6°N
      text cell-3-axis-title-y: y
      text cell-4-panel-1-1: 82°W | 81°W | 80°W | 79°W | 78°W | 77°W | 76°W | 35.8°N | 36°N | 36.2°N | 36.4°N | 36.6°N
      text cell-4-axis-title-y: y
      key cell-1:p1-1:l1 (24)
      key cell-2:p1-1:l1 (24)
      key cell-3:p1-1:l1 (24)
      key cell-4:p1-1:l1 (24)
      key legend:color (6)
      model comp-1-legend (no meta)
      model cell-1-plot-background (no meta)
      model cell-1-panel-1-1 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=x data=[-82.0778, -75.7732] grid=TRUE/TRUE
        y: continuous identity aes=y data=[35.8155, 36.5896] grid=TRUE/TRUE
      model cell-2-plot-background (no meta)
      model cell-2-panel-1-1 cell=cell-2 cartesian=TRUE
        x: continuous identity aes=x data=[-82.0778, -75.7732] grid=TRUE/TRUE
        y: continuous identity aes=y data=[35.8155, 36.5896] grid=TRUE/TRUE
      model comp-2-legend (no meta)
      model cell-3-plot-background (no meta)
      model cell-3-panel-1-1 cell=cell-3 cartesian=TRUE
        x: continuous identity aes=x data=[-82.0778, -75.7732] grid=TRUE/TRUE
        y: continuous identity aes=y data=[35.8155, 36.5896] grid=TRUE/TRUE
      model cell-4-plot-background (no meta)
      model cell-4-panel-1-1 cell=cell-4 cartesian=TRUE
        x: continuous identity aes=x data=[-82.0778, -75.7732] grid=TRUE/TRUE
        y: continuous identity aes=y data=[35.8155, 36.5896] grid=TRUE/TRUE
      meta cell-1:p1-1:l1: tooltip=24 legend=24 join=24
      meta cell-2:p1-1:l1: tooltip=24 legend=24 join=24
      meta cell-3:p1-1:l1: tooltip=24 legend=24 join=24
      meta cell-4:p1-1:l1: tooltip=24 legend=24 join=24
      meta legend:color: legend_for=6 tooltip=6
      lint scales: none

# case 13: container=nested facet=wrap legend=inside sec=none coord=flip marginal=none inset=plot xlab=short page=narrow titles=titles interact=none anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=nested facet=wrap legend=inside sec=none coord=flip marginal=none inset=plot xlab=short page=narrow titles=titles interact=none anim=none
      known wrong: VP-238: the inset (title and x title) is not laid out on its box
      known wrong: VP-239: a too-narrow page is not handled
      known wrong: VP-254: a composition carries no lint scales
      warning: Not enough height for the panels: left out the cell horizontal axis titles.
      i Make the plot (or its composition cell) taller to keep them.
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
          cell-1-legend-inside-anchor
            cell-1-legend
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
          cell-2-axis-y-1
          cell-2-axis-x-3
          cell-2-axis-title-y
          cell-2-axis-title-x
          cell-2-legend-inside-anchor
            cell-2-legend
      cell-3-panel-1-1 {layer-1-point-g13, layer-1-point-g14, layer-1-point-g15}
      cell-3-axis-y-4
      cell-3-axis-x-3
      cell-3-axis-title-y
      cell-3-axis-title-x
      cell-3-legend-inside-anchor
        cell-3-legend
      cell-4-panel-1-1 {layer-1-point-g16, layer-1-point-g17, layer-1-point-g18}
      cell-4-axis-y-12
      cell-4-axis-x-3
      cell-4-axis-title-y
      cell-4-axis-title-x
      cell-4-legend-inside-anchor
        cell-4-legend
      pan: cell-1-panel-1-1, cell-1-panel-1-2, cell-1-panel-2-1, cell-1-inset-1-panel-1-1, cell-2-panel-1-1, cell-3-panel-1-1, cell-4-panel-1-1
      text <root>: A title | A subtitle | A caption
      text cell-1-strip-1-1: 3
      text cell-1-strip-1-2: 4
      text cell-1-strip-2-1: 5
      text cell-1-axis-title-y: wt
      text cell-1-legend: cyl_f | 4 | 6 | 8
      text cell-1-inset-1-axis-title-y: count
      text cell-1-inset-1-axis-title-x: mpg
      text cell-1-inset-1-panel-area: Inset
      text cell-2-axis-title-y: hp
      text cell-2-axis-title-x: qsec
      text cell-2-legend: cyl_f | 4 | 6 | 8
      text cell-3-axis-title-y: disp
      text cell-3-axis-title-x: drat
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
      model cell-1-panel-2-1 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
        y: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
      model cell-1-strip-1-1 (no meta)
      model cell-1-strip-1-2 (no meta)
      model cell-1-strip-2-1 (no meta)
      model cell-1-legend (no meta)
      model cell-1-inset-1-plot-background (no meta)
      model cell-1-inset-1-panel-1-1 cell=cell-1:inset-1 cartesian=TRUE
        x: continuous identity aes=x data=[8.72143, 35.5786] grid=TRUE/TRUE
        y: continuous identity aes=y data=[0, 8] grid=TRUE/TRUE
      model cell-2-plot-background (no meta)
      model cell-2-panel-1-1 cell=cell-2 cartesian=TRUE
        x: continuous identity aes=y data=[14.5, 22.9] grid=TRUE/TRUE
        y: continuous identity aes=x data=[52, 335] grid=TRUE/TRUE
      model cell-2-legend (no meta)
      model cell-3-panel-1-1 cell=cell-3 cartesian=TRUE
        x: continuous identity aes=y data=[2.76, 4.93] grid=TRUE/TRUE
        y: continuous identity aes=x data=[71.1, 472] grid=TRUE/TRUE
      model cell-3-legend (no meta)
      model cell-4-panel-1-1 cell=cell-4 cartesian=TRUE
        x: continuous identity aes=y data=[52, 335] grid=TRUE/TRUE
        y: continuous identity aes=x data=[14.5, 22.9] grid=TRUE/TRUE
      model cell-4-legend (no meta)
      lint scales: none

# case 14: container=nested facet=grid legend=collect sec=both coord=cartesian marginal=none inset=panel xlab=long page=mid titles=tags interact=none anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=nested facet=grid legend=collect sec=both coord=cartesian marginal=none inset=panel xlab=long page=mid titles=tags interact=none anim=none
      known wrong: VP-237: thinned x labels collide with neighbouring panels or cells
      known wrong: VP-238: the inset (title and x title) is not laid out on its box
      known wrong: VP-240: the independent layout drops cell rows before the figure title
      known wrong: VP-249: secondary x labels never thin
      known wrong: VP-254: a composition carries no lint scales
      warning: Not enough height for the panels: left out the cell secondary x axes, cell x-axis titles, and cell x tick labels.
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
          cell-1-legend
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
          cell-2-legend
      cell-3-panel-1-1 {layer-1-point-g15, layer-1-point-g16, layer-1-point-g17}
      cell-3-axis-y-4
      cell-3-axis-y2-4
      cell-3-axis-title-y
      cell-3-legend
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
      text cell-1-axis-title-y: mpg
      text cell-1-legend: cyl_f | 4 | 6 | 8
      text cell-1-inset-1-axis-title-y: count
      text cell-1-inset-1-axis-title-x: mpg
      text cell-1-inset-1-panel-area: Inset
      text cell-2-axis-title-y: qsec
      text cell-2-legend: cyl_f | 4 | 6 | 8
      text cell-3-axis-title-y: drat
      text cell-3-legend: cyl_f | 4 | 6 | 8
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
      model cell-1-legend (no meta)
      model cell-1-inset-1-plot-background (no meta)
      model cell-1-inset-1-panel-1-1 cell=cell-1:inset-1 cartesian=TRUE
        x: continuous identity aes=x data=[8.72143, 35.5786] grid=TRUE/TRUE
        y: continuous identity aes=y data=[0, 8] grid=TRUE/TRUE
      model cell-2-plot-background (no meta)
      model cell-2-panel-1-1 cell=cell-2 cartesian=TRUE
        x: continuous identity aes=x data=[52, 335] grid=TRUE/TRUE
        y: continuous identity aes=y data=[14.5, 22.9] grid=TRUE/TRUE
      model cell-2-legend (no meta)
      model cell-3-panel-1-1 cell=cell-3 cartesian=TRUE
        x: continuous identity aes=x data=[71.1, 472] grid=TRUE/TRUE
        y: continuous identity aes=y data=[2.76, 4.93] grid=TRUE/TRUE
      model cell-3-legend (no meta)
      model cell-4-panel-1-1 cell=cell-4 cartesian=TRUE
        x: continuous identity aes=x data=[14.5, 22.9] grid=TRUE/TRUE
        y: continuous identity aes=y data=[52, 335] grid=TRUE/TRUE
      model cell-4-legend (no meta)
      lint scales: none

# case 16: container=as_mark facet=none legend=none sec=both coord=sf marginal=none inset=none xlab=short page=short titles=titles interact=keys anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=as_mark facet=none legend=none sec=both coord=sf marginal=none inset=none xlab=short page=short titles=titles interact=keys anim=none
      note: secondary axes left out: a map rejects them (VP-259)
      warning: Not enough height for the panels: left out the title and x-axis title.
      i Make the plot (or its composition cell) taller to keep them.
      warning: Not enough height for the panels: left out the caption, subtitle, title, and x-axis title.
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
                mark-1-axis-y-1
                mark-1-axis-x-3
                mark-1-axis-title-y
          axis-y-1
          axis-x-3
          axis-title-y
      pan: panel-1-1, mark-1-panel-1-1
      text mark-1-panel-1-1: 82°W | 81°W | 80°W | 79°W | 78°W | 77°W | 76°W | 35.8°N | 36°N | 36.2°N | 36.4°N | 36.6°N
      text mark-1-axis-title-y: y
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
      meta mark-1: legend=24 join=24
      lint scales: none

# case 18: container=as_mark facet=grid legend=inside sec=x coord=cartesian marginal=none inset=none xlab=long page=short titles=none interact=none anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=as_mark facet=grid legend=inside sec=x coord=cartesian marginal=none inset=none xlab=long page=short titles=none interact=none anim=none
      known wrong: VP-237: thinned x labels collide with neighbouring panels or cells
      known wrong: VP-249: secondary x labels never thin
      warning: Not enough height for the panels: left out the x-axis title.
      i Make the plot (or its composition cell) taller to keep them.
      warning: Not enough height for the panels: left out the secondary x axis, x-axis title, and x tick labels.
      ! The panels still have almost no room.
      i Make the plot (or its composition cell) taller to keep them.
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
                mark-1-axis-y-2
                mark-1-axis-y-4
                mark-1-strip-col-1
                mark-1-strip-col-2
                mark-1-strip-col-3
                mark-1-strip-row-1
                mark-1-strip-row-2
                mark-1-axis-title-y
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
      model mark-1-strip-col-1 (no meta)
      model mark-1-strip-col-2 (no meta)
      model mark-1-strip-col-3 (no meta)
      model mark-1-strip-row-1 (no meta)
      model mark-1-strip-row-2 (no meta)
      model mark-1-legend (no meta)
      lint scales: none

# case 19: container=single facet=none legend=inside sec=y coord=fixed marginal=none inset=none xlab=short page=mid titles=titles interact=tooltip anim=states

    Code
      cat(lines, sep = "\n")
    Output
      container=single facet=none legend=inside sec=y coord=fixed marginal=none inset=none xlab=short page=mid titles=titles interact=tooltip anim=states
      warning: Some keyframes will cut rather than tween.
      * "3 -> 4", "4 -> 5", and "5 -> 3": some marks cannot be matched between the states (an unkeyed decoration that comes and goes, or a line or path whose number of points changes and cannot be morphed), so they switch halfway through instead of moving.
      i Marks are matched by their identity (see `animate()`); one that is only in one state fades in or out.
      warning: Not enough height for the panels: left out the caption and subtitle.
      i Make the plot (or its composition cell) taller to keep them.
      -- frame 1
      plot
        plot-background
        panel-area
          panel-1-1 {layer-1-point-g1, layer-1-point-g2, layer-1-point-g3, layer-2-line-g4, layer-2-line-g5, layer-2-line-g6}
          axis-y-2
          axis-x-3
          axis-y2-2
          axis-title-y
          axis-title-x
          legend-inside-anchor
            legend
      pan: panel-1-1
      text axis-title-y: mpg
      text axis-title-x: wt
      text legend: cyl_f | 4 | 6 | 8
      text panel-area: A title
      key <bare> (26)
      key legend:color (3)
      -- frame 3
      plot
        plot-background
        panel-area
          panel-1-1 {layer-1-point-g1, layer-1-point-g2, layer-1-point-g3, layer-2-line-g4, layer-2-line-g5, layer-2-line-g6}
          axis-y-2
          axis-x-3
          axis-y2-2
          axis-title-y
          axis-title-x
          legend-inside-anchor
            legend
      pan: panel-1-1
      text axis-title-y: mpg
      text axis-title-x: wt
      text legend: cyl_f | 4 | 6 | 8
      text panel-area: A title
      key <bare> (18)
      key legend:color (3)
      -- keyframe first
      model plot-background (no meta)
      model panel-1-1 cartesian=TRUE
        x: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
      model legend (no meta)
      meta <bare>: tooltip=15 legend=15
      meta legend:color: tooltip=3 legend_for=3
      -- keyframe last
      model plot-background (no meta)
      model panel-1-1 cartesian=TRUE
        x: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
      model legend (no meta)
      meta <bare>: tooltip=5 legend=5
      meta legend:color: tooltip=3 legend_for=3
      lint scales: color(3)

# case 20: container=hconcat facet=none legend=none sec=none coord=flip marginal=none inset=none xlab=short page=mid titles=none interact=keys anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=hconcat facet=none legend=none sec=none coord=flip marginal=none inset=none xlab=short page=mid titles=none interact=keys anim=none
      known wrong: VP-254: a composition carries no lint scales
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
      model cell-2-panel-1-1 cell=cell-2 cartesian=TRUE
        x: continuous identity aes=y data=[14.5, 22.9] grid=TRUE/TRUE
        y: continuous identity aes=x data=[52, 335] grid=TRUE/TRUE
      meta cell-1: legend=32 join=32
      meta cell-2: legend=32 join=32
      lint scales: none

# case 23: container=hconcat facet=none legend=collect sec=x coord=cartesian marginal=none inset=none xlab=short page=narrow titles=none interact=selection anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=hconcat facet=none legend=collect sec=x coord=cartesian marginal=none inset=none xlab=short page=narrow titles=none interact=selection anim=none
      known wrong: VP-239: a too-narrow page is not handled
      known wrong: VP-254: a composition carries no lint scales
      legend
      cell-1-panel-1-1 {layer-1-point-g1, layer-1-point-g2, layer-1-point-g3}
      cell-1-axis-y-6
      cell-1-axis-x-3
      cell-1-axis-x2-3
      cell-1-axis-title-y
      cell-1-axis-title-x
      cell-1-axis-title-x2
      cell-2-panel-1-1 {layer-1-point-g4, layer-1-point-g5, layer-1-point-g6}
      cell-2-axis-y-6
      cell-2-axis-x-8
      cell-2-axis-x2-8
      cell-2-axis-title-y
      cell-2-axis-title-x
      cell-2-axis-title-x2
      pan: cell-1-panel-1-1, cell-2-panel-1-1
      text legend: cyl_f | 4 | 6 | 8
      text cell-1-axis-title-y: mpg
      text cell-1-axis-title-x: wt
      text cell-1-axis-title-x2: twice
      text cell-2-axis-title-y: qsec
      text cell-2-axis-title-x: hp
      text cell-2-axis-title-x2: twice
      key cell-1:p1-1:l1 (32)
      key cell-2:p1-1:l1 (32)
      key legend:color (3)
      model legend (no meta)
      model cell-1-panel-1-1 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
      model cell-2-panel-1-1 cell=cell-2 cartesian=TRUE
        x: continuous identity aes=x data=[52, 335] grid=TRUE/TRUE
        y: continuous identity aes=y data=[14.5, 22.9] grid=TRUE/TRUE
      meta cell-1:p1-1:l1: legend=32 cond=32 join=32
      meta cell-2:p1-1:l1: legend=32 cond=32 join=32
      meta legend:color: legend_for=3 tooltip=3
      cond: cell-1:pick:color, cell-2:pick:color
      lint scales: none

# case 24: container=vconcat facet=none legend=none sec=none coord=flip marginal=none inset=none xlab=long page=narrow titles=tags interact=keys anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=vconcat facet=none legend=none sec=none coord=flip marginal=none inset=none xlab=long page=narrow titles=tags interact=keys anim=none
      known wrong: VP-239: a too-narrow page is not handled
      known wrong: VP-254: a composition carries no lint scales
      cell-1-panel-1-1 {layer-1-point-g1, layer-1-point-g2, layer-1-point-g3}
      cell-1-axis-y-5
      cell-1-axis-x-3
      cell-1-axis-title-y
      cell-1-axis-title-x
      cell-2-panel-1-1 {layer-1-point-g4, layer-1-point-g5, layer-1-point-g6}
      cell-2-axis-y-14
      cell-2-axis-x-3
      cell-2-axis-title-y
      cell-2-axis-title-x
      pan: cell-1-panel-1-1, cell-2-panel-1-1
      text cell-1-axis-title-y: wt
      text cell-1-axis-title-x: mpg
      text cell-2-axis-title-y: hp
      text cell-2-axis-title-x: qsec
      text <root>: A | B
      key cell-1 (32)
      key cell-2 (32)
      model cell-1-panel-1-1 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
        y: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
      model cell-2-panel-1-1 cell=cell-2 cartesian=TRUE
        x: continuous identity aes=y data=[14.5, 22.9] grid=TRUE/TRUE
        y: continuous identity aes=x data=[52, 335] grid=TRUE/TRUE
      meta cell-1: legend=32 join=32
      meta cell-2: legend=32 join=32
      lint scales: none

# case 26: container=vconcat facet=none legend=inside sec=y coord=cartesian marginal=none inset=none xlab=short page=short titles=tags interact=none anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=vconcat facet=none legend=inside sec=y coord=cartesian marginal=none inset=none xlab=short page=short titles=tags interact=none anim=none
      known wrong: VP-254: a composition carries no lint scales
      warning: Not enough height for the panels: left out the cell x-axis titles and cell x tick labels.
      ! The panels still have almost no room.
      i Make the plot (or its composition cell) taller to keep them.
      cell-1-panel-1-1 {layer-1-point-g1, layer-1-point-g2, layer-1-point-g3}
      cell-1-axis-y-5
      cell-1-axis-y2-5
      cell-1-axis-title-y
      cell-1-legend-inside-anchor
        cell-1-legend
      cell-2-panel-1-1 {layer-1-point-g4, layer-1-point-g5, layer-1-point-g6}
      cell-2-axis-y-14
      cell-2-axis-y2-14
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
      lint scales: none

# case 28: container=fallback facet=none legend=bottom sec=x coord=cartesian marginal=none inset=panel xlab=short page=narrow titles=tags interact=tooltip anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=fallback facet=none legend=bottom sec=x coord=cartesian marginal=none inset=panel xlab=short page=narrow titles=tags interact=tooltip anim=none
      known wrong: VP-238: the inset (title and x title) is not laid out on its box
      known wrong: VP-239: a too-narrow page is not handled
      known wrong: VP-254: a composition carries no lint scales
      cell-1-plot
        cell-1-plot-background
        cell-1-panel-area
          cell-1-panel-1-1 {layer-1-point-g1, layer-1-point-g2, layer-1-point-g3}
          cell-1-axis-y-3
          cell-1-axis-x-3
          cell-1-axis-x2-3
          cell-1-axis-title-y
          cell-1-axis-title-x
          cell-1-axis-title-x2
          cell-1-legend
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
          cell-2-panel-1-1 {layer-1-point-g5, layer-1-point-g6, layer-1-point-g7}
          cell-2-panel-1-2 {layer-1-point-g8, layer-1-point-g9}
          cell-2-panel-2-1 {layer-1-point-g10, layer-1-point-g11, layer-1-point-g12}
          cell-2-axis-y-4
          cell-2-axis-y-7
          cell-2-axis-x-3
          cell-2-axis-x-5
          cell-2-axis-x2-3
          cell-2-axis-x2-5
          cell-2-strip-1-1
          cell-2-strip-1-2
          cell-2-strip-2-1
          cell-2-axis-title-y
          cell-2-axis-title-x
          cell-2-axis-title-x2
          cell-2-legend
      pan: cell-1-panel-1-1, cell-1-inset-1-panel-1-1, cell-2-panel-1-1, cell-2-panel-1-2, cell-2-panel-2-1
      text <root>: A | B
      text cell-1-axis-title-y: mpg
      text cell-1-axis-title-x: wt
      text cell-1-axis-title-x2: twice
      text cell-1-legend: cyl_f | 4 | 6 | 8
      text cell-1-inset-1-axis-title-y: count
      text cell-1-inset-1-axis-title-x: mpg
      text cell-1-inset-1-panel-area: Inset
      text cell-2-strip-1-1: 3
      text cell-2-strip-1-2: 4
      text cell-2-strip-2-1: 5
      text cell-2-axis-title-y: qsec
      text cell-2-axis-title-x: hp
      text cell-2-axis-title-x2: twice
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
      model cell-2-strip-1-1 (no meta)
      model cell-2-strip-1-2 (no meta)
      model cell-2-strip-2-1 (no meta)
      model cell-2-legend (no meta)
      meta cell-1:p1-1:l1: tooltip=32 legend=32 join=32
      meta cell-2:p1-1:l1: tooltip=15 legend=15 join=15
      meta cell-2:p1-2:l1: tooltip=12 legend=12 join=12
      meta cell-2:p2-1:l1: tooltip=5 legend=5 join=5
      meta legend:color: tooltip=6 legend_for=6
      lint scales: none

# case 29: container=fallback facet=wrap legend=collect sec=none coord=fixed marginal=none inset=plot xlab=short page=mid titles=tags interact=none anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=fallback facet=wrap legend=collect sec=none coord=fixed marginal=none inset=plot xlab=short page=mid titles=tags interact=none anim=none
      known wrong: VP-238: the inset (title and x title) is not laid out on its box
      known wrong: VP-240: the independent layout drops cell rows before the figure title
      known wrong: VP-254: a composition carries no lint scales
      warning: Not enough height for the panels: left out the cell x-axis titles and cell x tick labels.
      ! The panels still have almost no room.
      i Make the plot (or its composition cell) taller to keep them.
      legend
      cell-1-plot
        cell-1-plot-background
        cell-1-panel-area
          cell-1-panel-1-1 {layer-1-point-g1, layer-1-point-g2, layer-1-point-g3}
          cell-1-panel-1-2 {layer-1-point-g4, layer-1-point-g5}
          cell-1-panel-2-1 {layer-1-point-g6, layer-1-point-g7, layer-1-point-g8}
          cell-1-axis-y-2
          cell-1-axis-y-5
          cell-1-strip-1-1
          cell-1-strip-1-2
          cell-1-strip-2-1
          cell-1-axis-title-y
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
          cell-2-panel-1-2 {layer-1-point-g13, layer-1-point-g14}
          cell-2-panel-2-1 {layer-1-point-g15, layer-1-point-g16, layer-1-point-g17}
          cell-2-axis-y-2
          cell-2-axis-y-5
          cell-2-strip-1-1
          cell-2-strip-1-2
          cell-2-strip-2-1
          cell-2-axis-title-y
      pan: cell-1-panel-1-1, cell-1-panel-1-2, cell-1-panel-2-1, cell-1-inset-1-panel-1-1, cell-2-panel-1-1, cell-2-panel-1-2, cell-2-panel-2-1
      text legend: cyl_f | 4 | 6 | 8
      text <root>: A | B
      text cell-1-strip-1-1: 3
      text cell-1-strip-1-2: 4
      text cell-1-strip-2-1: 5
      text cell-1-axis-title-y: mpg
      text cell-1-inset-1-axis-title-y: count
      text cell-1-inset-1-axis-title-x: mpg
      text cell-1-inset-1-panel-area: Inset
      text cell-2-strip-1-1: 3
      text cell-2-strip-1-2: 4
      text cell-2-strip-2-1: 5
      text cell-2-axis-title-y: qsec
      model legend (no meta)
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
      model cell-1-strip-1-1 (no meta)
      model cell-1-strip-1-2 (no meta)
      model cell-1-strip-2-1 (no meta)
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
      lint scales: none

# case 30: container=indep facet=none legend=right sec=y coord=sf marginal=none inset=plot xlab=short page=narrow titles=none interact=none anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=indep facet=none legend=right sec=y coord=sf marginal=none inset=plot xlab=short page=narrow titles=none interact=none anim=none
      note: secondary axes left out: a map rejects them (VP-259)
      known wrong: VP-238: the inset (title and x title) is not laid out on its box
      known wrong: VP-239: a too-narrow page is not handled
      known wrong: VP-254: a composition carries no lint scales
      cell-1-plot
        cell-1-plot-background
        cell-1-panel-area
          cell-1-panel-1-1 {layer-1-sf-g1, layer-1-sf-g2, layer-1-sf-g3}
          cell-1-axis-y-1
          cell-1-axis-x-3
          cell-1-axis-title-y
          cell-1-axis-title-x
          cell-1-legend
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
          cell-2-panel-1-1 {layer-1-sf-g5, layer-1-sf-g6, layer-1-sf-g7}
          cell-2-axis-y-1
          cell-2-axis-x-3
          cell-2-axis-title-y
          cell-2-axis-title-x
          cell-2-legend
      pan: cell-1-panel-1-1, cell-1-inset-1-panel-1-1, cell-2-panel-1-1
      text cell-1-panel-1-1: 82°W | 81°W | 80°W | 79°W | 78°W | 77°W | 76°W | 35.8°N | 36°N | 36.2°N | 36.4°N | 36.6°N
      text cell-1-axis-title-y: y
      text cell-1-axis-title-x: x
      text cell-1-legend: grp | a | b | c
      text cell-1-inset-1-axis-title-y: count
      text cell-1-inset-1-axis-title-x: mpg
      text cell-1-inset-1-panel-area: Inset
      text cell-2-panel-1-1: 82°W | 81°W | 80°W | 79°W | 78°W | 77°W | 76°W | 35.8°N | 36°N | 36.2°N | 36.4°N | 36.6°N
      text cell-2-axis-title-y: y
      text cell-2-axis-title-x: x
      text cell-2-legend: grp | a | b | c
      model cell-1-plot-background (no meta)
      model cell-1-panel-1-1 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=x data=[-82.0778, -75.7732] grid=TRUE/TRUE
        y: continuous identity aes=y data=[35.8155, 36.5896] grid=TRUE/TRUE
      model cell-1-legend (no meta)
      model cell-1-inset-1-plot-background (no meta)
      model cell-1-inset-1-panel-1-1 cell=cell-1:inset-1 cartesian=TRUE
        x: continuous identity aes=x data=[8.72143, 35.5786] grid=TRUE/TRUE
        y: continuous identity aes=y data=[0, 8] grid=TRUE/TRUE
      model cell-2-plot-background (no meta)
      model cell-2-panel-1-1 cell=cell-2 cartesian=TRUE
        x: continuous identity aes=x data=[-82.0778, -75.7732] grid=TRUE/TRUE
        y: continuous identity aes=y data=[35.8155, 36.5896] grid=TRUE/TRUE
      model cell-2-legend (no meta)
      lint scales: none

# case 31: container=indep facet=none legend=inside sec=none coord=flip marginal=none inset=panel xlab=short page=mid titles=none interact=selection anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=indep facet=none legend=inside sec=none coord=flip marginal=none inset=panel xlab=short page=mid titles=none interact=selection anim=none
      known wrong: VP-238: the inset (title and x title) is not laid out on its box
      known wrong: VP-240: the independent layout drops cell rows before the figure title
      known wrong: VP-254: a composition carries no lint scales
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
                cell-1-inset-1-axis-y-2
                cell-1-inset-1-axis-x-3
                cell-1-inset-1-axis-title-y
                cell-1-inset-1-axis-title-x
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
      text cell-1-inset-1-axis-title-y: count
      text cell-1-inset-1-axis-title-x: mpg
      text cell-1-inset-1-panel-area: Inset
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
      model cell-1-legend (no meta)
      model cell-1-inset-1-plot-background (no meta)
      model cell-1-inset-1-panel-1-1 cell=cell-1:inset-1 cartesian=TRUE
        x: continuous identity aes=x data=[8.72143, 35.5786] grid=TRUE/TRUE
        y: continuous identity aes=y data=[0, 8] grid=TRUE/TRUE
      model cell-2-plot-background (no meta)
      model cell-2-panel-1-1 cell=cell-2 cartesian=TRUE
        x: continuous identity aes=y data=[14.5, 22.9] grid=TRUE/TRUE
        y: continuous identity aes=x data=[52, 335] grid=TRUE/TRUE
      model cell-2-legend (no meta)
      meta cell-1:p1-1:l1: legend=32 cond=32 join=32
      meta cell-2:p1-1:l1: legend=32 cond=32 join=32
      meta legend:color: legend_for=6 tooltip=6
      cond: cell-1:pick:color, cell-2:pick:color
      lint scales: none

# case 32: container=nested facet=none legend=none sec=x coord=fixed marginal=none inset=none xlab=short page=short titles=none interact=selection anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=nested facet=none legend=none sec=x coord=fixed marginal=none inset=none xlab=short page=short titles=none interact=selection anim=none
      known wrong: VP-240: the independent layout drops cell rows before the figure title
      known wrong: VP-254: a composition carries no lint scales
      warning: Not enough height for the panels: left out the cell secondary x axes, cell x-axis titles, and cell x tick labels.
      ! The panels still have almost no room.
      i Make the plot (or its composition cell) taller to keep them.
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
          cell-2-axis-y-1
          cell-2-axis-title-y
      cell-3-plot
        cell-3-plot-background
        cell-3-panel-area
          cell-3-panel-1-1 {layer-1-point-g7, layer-1-point-g8, layer-1-point-g9}
          cell-3-axis-y-1
          cell-3-axis-title-y
      cell-4-plot
        cell-4-plot-background
        cell-4-panel-area
          cell-4-panel-1-1 {layer-1-point-g10, layer-1-point-g11, layer-1-point-g12}
          cell-4-axis-y-1
          cell-4-axis-title-y
      pan: cell-1-panel-1-1, cell-2-panel-1-1, cell-3-panel-1-1, cell-4-panel-1-1
      text cell-1-axis-title-y: mpg
      text cell-2-axis-title-y: qsec
      text cell-3-axis-title-y: drat
      text cell-4-axis-title-y: hp
      key cell-1:p1-1:l1 (32)
      key cell-2:p1-1:l1 (32)
      key cell-3:p1-1:l1 (32)
      key cell-4:p1-1:l1 (32)
      model cell-1-plot-background (no meta)
      model cell-1-panel-1-1 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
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
      meta cell-1:p1-1:l1: legend=32 cond=32 join=32
      meta cell-2:p1-1:l1: legend=32 cond=32 join=32
      meta cell-3:p1-1:l1: legend=32 cond=32 join=32
      meta cell-4:p1-1:l1: legend=32 cond=32 join=32
      cond: cell-1:pick:color, cell-2:pick:color, cell-3:pick:color, cell-4:pick:color
      lint scales: none

# case 34: container=nested facet=none legend=bottom sec=none coord=polar marginal=none inset=plot xlab=short page=mid titles=titles interact=none anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=nested facet=none legend=bottom sec=none coord=polar marginal=none inset=plot xlab=short page=mid titles=titles interact=none anim=none
      known wrong: VP-238: the inset (title and x title) is not laid out on its box
      known wrong: VP-239: a bottom legend is never dropped on a short page
      known wrong: VP-240: the independent layout drops cell rows before the figure title
      known wrong: VP-254: a composition carries no lint scales
      cell-1-plot
        cell-1-plot-background
        cell-1-panel-area
          cell-1-panel-1-1 {layer-1-point-g1, layer-1-point-g2, layer-1-point-g3}
          cell-1-legend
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
          cell-2-panel-1-1 {layer-1-point-g5, layer-1-point-g6, layer-1-point-g7}
          cell-2-legend
      cell-3-plot
        cell-3-plot-background
        cell-3-panel-area
          cell-3-panel-1-1 {layer-1-point-g8, layer-1-point-g9, layer-1-point-g10}
          cell-3-legend
      cell-4-plot
        cell-4-plot-background
        cell-4-panel-area
          cell-4-panel-1-1 {layer-1-point-g11, layer-1-point-g12, layer-1-point-g13}
          cell-4-legend
      pan: cell-1-inset-1-panel-1-1
      text <root>: A title | A subtitle | A caption
      text cell-1-panel-1-1: 2 | 3 | 4 | 5 | 15 | 20 | 25 | 30
      text cell-1-legend: cyl_f | 4 | 6 | 8
      text cell-1-inset-1-axis-title-y: count
      text cell-1-inset-1-axis-title-x: mpg
      text cell-1-inset-1-panel-area: Inset
      text cell-2-panel-1-1: 100 | 150 | 200 | 250 | 300 | 15.0 | 17.5 | 20.0 | 22.5
      text cell-2-legend: cyl_f | 4 | 6 | 8
      text cell-3-panel-1-1: 100 | 200 | 300 | 400 | 3.0 | 3.5 | 4.0 | 4.5
      text cell-3-legend: cyl_f | 4 | 6 | 8
      text cell-4-panel-1-1: 15.0 | 17.5 | 20.0 | 22.5 | 100 | 150 | 200 | 250 | 300
      text cell-4-legend: cyl_f | 4 | 6 | 8
      model cell-1-plot-background (no meta)
      model cell-1-panel-1-1 (no meta)
      model cell-1-legend (no meta)
      model cell-1-inset-1-plot-background (no meta)
      model cell-1-inset-1-panel-1-1 cell=cell-1:inset-1 cartesian=TRUE
        x: continuous identity aes=x data=[8.72143, 35.5786] grid=TRUE/TRUE
        y: continuous identity aes=y data=[0, 8] grid=TRUE/TRUE
      model cell-2-plot-background (no meta)
      model cell-2-panel-1-1 (no meta)
      model cell-2-legend (no meta)
      model cell-3-plot-background (no meta)
      model cell-3-panel-1-1 (no meta)
      model cell-3-legend (no meta)
      model cell-4-plot-background (no meta)
      model cell-4-panel-1-1 (no meta)
      model cell-4-legend (no meta)
      lint scales: none

# case 35: container=as_mark facet=none legend=bottom sec=y coord=fixed marginal=none inset=none xlab=short page=mid titles=tags interact=tooltip anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=as_mark facet=none legend=bottom sec=y coord=fixed marginal=none inset=none xlab=short page=mid titles=tags interact=tooltip anim=none
      known wrong: VP-239: a bottom legend is never dropped on a short page
      warning: Not enough height for the panels: left out the x-axis title and x tick labels.
      i Make the plot (or its composition cell) taller to keep them.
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
                mark-1-legend
          axis-y-1
          axis-x-3
          axis-title-y
          axis-title-x
      pan: panel-1-1, mark-1-panel-1-1
      text mark-1-axis-title-y: mpg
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
      model mark-1-legend (no meta)
      meta legend:color: tooltip=3 legend_for=3
      meta mark-1:p1-1:l1: tooltip=32 legend=32 join=32
      lint scales: none

# case 36: container=single facet=none legend=none sec=both coord=cartesian marginal=none inset=none xlab=short page=narrow titles=none interact=selection anim=states

    Code
      cat(lines, sep = "\n")
    Output
      container=single facet=none legend=none sec=both coord=cartesian marginal=none inset=none xlab=short page=narrow titles=none interact=selection anim=states
      known wrong: VP-239: a too-narrow page is not handled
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
      meta <bare>: legend=18 cond=15
      cond: pick:color
      -- keyframe last
      model plot-background (no meta)
      model panel-1-1 cartesian=TRUE
        x: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
      meta <bare>: legend=8 cond=5
      cond: pick:color
      lint scales: color(3)

# case 37: container=hconcat facet=none legend=none sec=both coord=cartesian marginal=none inset=none xlab=short page=short titles=none interact=none anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=hconcat facet=none legend=none sec=both coord=cartesian marginal=none inset=none xlab=short page=short titles=none interact=none anim=none
      known wrong: VP-254: a composition carries no lint scales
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
      model cell-2-panel-1-1 cell=cell-2 cartesian=TRUE
        x: continuous identity aes=x data=[52, 335] grid=TRUE/TRUE
        y: continuous identity aes=y data=[14.5, 22.9] grid=TRUE/TRUE
      lint scales: none

# case 39: container=single facet=grid legend=none sec=none coord=polar marginal=none inset=none xlab=short page=narrow titles=none interact=keys anim=states

    Code
      cat(lines, sep = "\n")
    Output
      container=single facet=grid legend=none sec=none coord=polar marginal=none inset=none xlab=short page=narrow titles=none interact=keys anim=states
      known wrong: VP-239: a too-narrow page is not handled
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
      text panel-1-1: 2 | 3 | 4 | 5 | 15 | 20 | 25 | 30
      text panel-1-2: 2 | 3 | 4 | 5 | 15 | 20 | 25 | 30
      text panel-1-3: 2 | 3 | 4 | 5 | 15 | 20 | 25 | 30
      text panel-2-1: 2 | 3 | 4 | 5 | 15 | 20 | 25 | 30
      text panel-2-2: 2 | 3 | 4 | 5 | 15 | 20 | 25 | 30
      text panel-2-3: 2 | 3 | 4 | 5 | 15 | 20 | 25 | 30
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
      text panel-1-1: 2 | 3 | 4 | 5 | 15 | 20 | 25 | 30
      text panel-1-2: 2 | 3 | 4 | 5 | 15 | 20 | 25 | 30
      text panel-1-3: 2 | 3 | 4 | 5 | 15 | 20 | 25 | 30
      text panel-2-1: 2 | 3 | 4 | 5 | 15 | 20 | 25 | 30
      text panel-2-2: 2 | 3 | 4 | 5 | 15 | 20 | 25 | 30
      text panel-2-3: 2 | 3 | 4 | 5 | 15 | 20 | 25 | 30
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

# case 41: container=as_mark facet=none legend=none sec=none coord=flip marginal=none inset=none xlab=short page=narrow titles=none interact=none anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=as_mark facet=none legend=none sec=none coord=flip marginal=none inset=none xlab=short page=narrow titles=none interact=none anim=none
      known wrong: VP-239: a too-narrow page is not handled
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
      lint scales: none

# case 43: container=hconcat facet=none legend=right sec=none coord=cartesian marginal=density inset=none xlab=long page=mid titles=titles interact=keys anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=hconcat facet=none legend=right sec=none coord=cartesian marginal=density inset=none xlab=long page=mid titles=titles interact=keys anim=none
      known wrong: VP-237: thinned x labels collide with neighbouring panels or cells
      known wrong: VP-245: marginals vanish in aligned cells
      known wrong: VP-254: a composition carries no lint scales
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
      key cell-1 (32)
      key cell-2 (32)
      key legend:color (6)
      model cell-1-panel-1-1 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
      model cell-1-legend (no meta)
      model cell-2-panel-1-1 cell=cell-2 cartesian=TRUE
        x: continuous identity aes=x data=[52, 335] grid=TRUE/TRUE
        y: continuous identity aes=y data=[14.5, 22.9] grid=TRUE/TRUE
      model cell-2-legend (no meta)
      meta cell-1: legend=32 join=32
      meta cell-2: legend=32 join=32
      meta legend:color: legend_for=6 tooltip=6
      lint scales: none

# case 44: container=vconcat facet=none legend=bottom sec=none coord=cartesian marginal=density inset=none xlab=short page=short titles=tags interact=selection anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=vconcat facet=none legend=bottom sec=none coord=cartesian marginal=density inset=none xlab=short page=short titles=tags interact=selection anim=none
      known wrong: VP-239: a bottom legend is never dropped on a short page
      known wrong: VP-245: marginals vanish in aligned cells
      known wrong: VP-254: a composition carries no lint scales
      warning: Not enough height for the panels: left out the cell x-axis titles and cell x tick labels.
      ! The panels still have almost no room.
      i Make the plot (or its composition cell) taller to keep them.
      cell-1-panel-1-1 {layer-1-point-g1, layer-1-point-g2, layer-1-point-g3}
      cell-1-axis-y-5
      cell-1-axis-title-y
      cell-1-legend
      cell-2-panel-1-1 {layer-1-point-g4, layer-1-point-g5, layer-1-point-g6}
      cell-2-axis-y-15
      cell-2-axis-title-y
      cell-2-legend
      pan: cell-1-panel-1-1, cell-2-panel-1-1
      text cell-1-axis-title-y: mpg
      text cell-1-legend: cyl_f | 4 | 6 | 8
      text cell-2-axis-title-y: qsec
      text cell-2-legend: cyl_f | 4 | 6 | 8
      text <root>: A | B
      key cell-1:p1-1:l1 (32)
      key cell-2:p1-1:l1 (32)
      key legend:color (6)
      model cell-1-panel-1-1 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
      model cell-1-legend (no meta)
      model cell-2-panel-1-1 cell=cell-2 cartesian=TRUE
        x: continuous identity aes=x data=[52, 335] grid=TRUE/TRUE
        y: continuous identity aes=y data=[14.5, 22.9] grid=TRUE/TRUE
      model cell-2-legend (no meta)
      meta cell-1:p1-1:l1: legend=32 cond=32 join=32
      meta cell-2:p1-1:l1: legend=32 cond=32 join=32
      meta legend:color: legend_for=6 tooltip=6
      cond: cell-1:pick:color, cell-2:pick:color
      lint scales: none

# case 45: container=fallback facet=none legend=inside sec=none coord=cartesian marginal=density inset=panel xlab=short page=narrow titles=none interact=tooltip anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=fallback facet=none legend=inside sec=none coord=cartesian marginal=density inset=panel xlab=short page=narrow titles=none interact=tooltip anim=none
      known wrong: VP-238: the inset (title and x title) is not laid out on its box
      known wrong: VP-239: a too-narrow page is not handled
      known wrong: VP-254: a composition carries no lint scales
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
          cell-1-legend-inside-anchor
            cell-1-legend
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
          cell-2-panel-1-1 {layer-1-point-g5, layer-1-point-g6, layer-1-point-g7}
          cell-2-panel-1-2 {layer-1-point-g8, layer-1-point-g9}
          cell-2-panel-2-1 {layer-1-point-g10, layer-1-point-g11, layer-1-point-g12}
          cell-2-axis-y-2
          cell-2-axis-y-5
          cell-2-axis-x-3
          cell-2-axis-x-5
          cell-2-strip-1-1
          cell-2-strip-1-2
          cell-2-strip-2-1
          cell-2-axis-title-y
          cell-2-axis-title-x
          cell-2-legend-inside-anchor
            cell-2-legend
      pan: cell-1-panel-1-1, cell-1-inset-1-panel-1-1, cell-2-panel-1-1, cell-2-panel-1-2, cell-2-panel-2-1
      text cell-1-axis-title-y: mpg
      text cell-1-axis-title-x: wt
      text cell-1-legend: cyl_f | 4 | 6 | 8
      text cell-1-inset-1-axis-title-y: count
      text cell-1-inset-1-axis-title-x: mpg
      text cell-1-inset-1-panel-area: Inset
      text cell-2-strip-1-1: 3
      text cell-2-strip-1-2: 4
      text cell-2-strip-2-1: 5
      text cell-2-axis-title-y: qsec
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
      model cell-2-strip-1-1 (no meta)
      model cell-2-strip-1-2 (no meta)
      model cell-2-strip-2-1 (no meta)
      model cell-2-legend (no meta)
      meta cell-1:p1-1:l1: tooltip=32 legend=32 join=32
      meta cell-2:p1-1:l1: tooltip=15 legend=15 join=15
      meta cell-2:p1-2:l1: tooltip=12 legend=12 join=12
      meta cell-2:p2-1:l1: tooltip=5 legend=5 join=5
      meta legend:color: tooltip=6 legend_for=6
      lint scales: none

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
      lint scales: none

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
      lint scales: none

# case 51: container=vtable facet=none legend=right sec=none coord=cartesian marginal=none inset=none xlab=short page=narrow titles=none interact=none anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=vtable facet=none legend=right sec=none coord=cartesian marginal=none inset=none xlab=short page=narrow titles=none interact=none anim=none
      known wrong: VP-239: a too-narrow page is not handled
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
      lint scales: none

# case 52: container=nested facet=wrap legend=nested_collect sec=x coord=fixed marginal=none inset=plot xlab=short page=short titles=tags interact=keys anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=nested facet=wrap legend=nested_collect sec=x coord=fixed marginal=none inset=plot xlab=short page=short titles=tags interact=keys anim=none
      known wrong: VP-238: the inset (title and x title) is not laid out on its box
      known wrong: VP-240: the independent layout drops cell rows before the figure title
      known wrong: VP-254: a composition carries no lint scales
      warning: Not enough height for the panels: left out the cell secondary x axes, cell x-axis titles, and cell x tick labels.
      ! The panels still have almost no room.
      i Make the plot (or its composition cell) taller to keep them.
      comp-1-legend
      cell-1-plot
        cell-1-plot-background
        cell-1-panel-area
          cell-1-panel-1-1 {layer-1-point-g1, layer-1-point-g2, layer-1-point-g3}
          cell-1-panel-1-2 {layer-1-point-g4, layer-1-point-g5}
          cell-1-panel-2-1 {layer-1-point-g6, layer-1-point-g7, layer-1-point-g8}
          cell-1-axis-y-2
          cell-1-axis-y-5
          cell-1-strip-1-1
          cell-1-strip-1-2
          cell-1-strip-2-1
          cell-1-axis-title-y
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
          cell-2-axis-y-1
          cell-2-axis-title-y
      comp-3-legend
      cell-3-plot
        cell-3-plot-background
        cell-3-panel-area
          cell-3-panel-1-1 {layer-1-point-g13, layer-1-point-g14, layer-1-point-g15}
          cell-3-axis-y-1
          cell-3-axis-title-y
      cell-4-plot
        cell-4-plot-background
        cell-4-panel-area
          cell-4-panel-1-1 {layer-1-point-g16, layer-1-point-g17, layer-1-point-g18}
          cell-4-axis-y-1
          cell-4-axis-title-y
      pan: cell-1-panel-1-1, cell-1-panel-1-2, cell-1-panel-2-1, cell-1-inset-1-panel-1-1, cell-2-panel-1-1, cell-3-panel-1-1, cell-4-panel-1-1
      text <root>: A | B
      text comp-1-legend: cyl_f | 4 | 6 | 8
      text cell-1-strip-1-1: 3
      text cell-1-strip-1-2: 4
      text cell-1-strip-2-1: 5
      text cell-1-axis-title-y: mpg
      text cell-1-inset-1-axis-title-y: count
      text cell-1-inset-1-axis-title-x: mpg
      text cell-1-inset-1-panel-area: Inset
      text cell-2-axis-title-y: qsec
      text comp-3-legend: cyl_f | 4 | 6 | 8
      text cell-3-axis-title-y: drat
      text cell-4-axis-title-y: hp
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
      model cell-1-panel-2-1 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
      model cell-1-strip-1-1 (no meta)
      model cell-1-strip-1-2 (no meta)
      model cell-1-strip-2-1 (no meta)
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
      meta cell-1: legend=32 join=32
      meta cell-2: legend=32 join=32
      meta cell-3: legend=32 join=32
      meta cell-4: legend=32 join=32
      meta legend:color: legend_for=6 tooltip=6
      lint scales: none

# case 53: container=nested facet=grid legend=nested_collect sec=y coord=cartesian marginal=none inset=none xlab=short page=narrow titles=none interact=selection anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=nested facet=grid legend=nested_collect sec=y coord=cartesian marginal=none inset=none xlab=short page=narrow titles=none interact=selection anim=none
      known wrong: VP-239: a too-narrow page is not handled
      known wrong: VP-254: a composition carries no lint scales
      comp-1-legend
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
          cell-1-axis-x-3
          cell-1-axis-x-5
          cell-1-axis-x-7
          cell-1-axis-y2-2
          cell-1-axis-y2-4
          cell-1-strip-col-1
          cell-1-strip-col-2
          cell-1-strip-col-3
          cell-1-strip-row-1
          cell-1-strip-row-2
          cell-1-axis-title-y
          cell-1-axis-title-x
      cell-2-plot
        cell-2-plot-background
        cell-2-panel-area
          cell-2-panel-1-1 {layer-1-point-g11, layer-1-point-g12, layer-1-point-g13}
          cell-2-axis-y-1
          cell-2-axis-x-3
          cell-2-axis-y2-1
          cell-2-axis-title-y
          cell-2-axis-title-x
      comp-2-legend
      cell-3-panel-1-1 {layer-1-point-g14, layer-1-point-g15, layer-1-point-g16}
      cell-3-axis-y-4
      cell-3-axis-x-3
      cell-3-axis-y2-4
      cell-3-axis-title-y
      cell-3-axis-title-x
      cell-4-panel-1-1 {layer-1-point-g17, layer-1-point-g18, layer-1-point-g19}
      cell-4-axis-y-12
      cell-4-axis-x-3
      cell-4-axis-y2-12
      cell-4-axis-title-y
      cell-4-axis-title-x
      pan: cell-1-panel-1-1, cell-1-panel-1-2, cell-1-panel-1-3, cell-1-panel-2-1, cell-1-panel-2-2, cell-1-panel-2-3, cell-2-panel-1-1, cell-3-panel-1-1, cell-4-panel-1-1
      text comp-1-legend: cyl_f | 4 | 6 | 8
      text cell-1-strip-col-1: 3
      text cell-1-strip-col-2: 4
      text cell-1-strip-col-3: 5
      text cell-1-strip-row-1: 0
      text cell-1-strip-row-2: 1
      text cell-1-axis-title-y: mpg
      text cell-1-axis-title-x: wt
      text cell-2-axis-title-y: qsec
      text cell-2-axis-title-x: hp
      text comp-2-legend: cyl_f | 4 | 6 | 8
      text cell-3-axis-title-y: drat
      text cell-3-axis-title-x: disp
      text cell-4-axis-title-y: hp
      text cell-4-axis-title-x: qsec
      key cell-1:p1-1:l1 (15)
      key cell-1:p1-2:l1 (4)
      key cell-1:p2-2:l1 (8)
      key cell-1:p2-3:l1 (5)
      key cell-2:p1-1:l1 (32)
      key cell-3:p1-1:l1 (32)
      key cell-4:p1-1:l1 (32)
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
      model cell-2-plot-background (no meta)
      model cell-2-panel-1-1 cell=cell-2 cartesian=TRUE
        x: continuous identity aes=x data=[52, 335] grid=TRUE/TRUE
        y: continuous identity aes=y data=[14.5, 22.9] grid=TRUE/TRUE
      model comp-2-legend (no meta)
      model cell-3-panel-1-1 cell=cell-3 cartesian=TRUE
        x: continuous identity aes=x data=[71.1, 472] grid=TRUE/TRUE
        y: continuous identity aes=y data=[2.76, 4.93] grid=TRUE/TRUE
      model cell-4-panel-1-1 cell=cell-4 cartesian=TRUE
        x: continuous identity aes=x data=[14.5, 22.9] grid=TRUE/TRUE
        y: continuous identity aes=y data=[52, 335] grid=TRUE/TRUE
      meta cell-1:p1-1:l1: legend=15 cond=15 join=15
      meta cell-1:p1-2:l1: legend=4 cond=4 join=4
      meta cell-1:p2-2:l1: legend=8 cond=8 join=8
      meta cell-1:p2-3:l1: legend=5 cond=5 join=5
      meta cell-2:p1-1:l1: legend=32 cond=32 join=32
      meta cell-3:p1-1:l1: legend=32 cond=32 join=32
      meta cell-4:p1-1:l1: legend=32 cond=32 join=32
      meta legend:color: legend_for=6 tooltip=6
      cond: cell-1:pick:color, cell-2:pick:color, cell-3:pick:color, cell-4:pick:color
      lint scales: none

# case 61: container=single facet=none legend=right sec=none coord=cartesian marginal=none inset=none xlab=long page=short titles=tags interact=none anim=states

    Code
      cat(lines, sep = "\n")
    Output
      container=single facet=none legend=right sec=none coord=cartesian marginal=none inset=none xlab=long page=short titles=tags interact=none anim=states
      warning: Some keyframes will cut rather than tween.
      * "3 -> 4", "4 -> 5", and "5 -> 3": some marks cannot be matched between the states (an unkeyed decoration that comes and goes, or a line or path whose number of points changes and cannot be morphed), so they switch halfway through instead of moving.
      i Marks are matched by their identity (see `animate()`); one that is only in one state fades in or out.
      warning: Not enough height for the panels: left out the x-axis title and x tick labels.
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
      model legend (no meta)
      -- keyframe last
      model plot-background (no meta)
      model panel-1-1 cartesian=TRUE
        x: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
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
      model legend (no meta)
      lint scales: color(3)

# case 74: container=indep facet=none legend=right sec=none coord=cartesian marginal=none inset=none xlab=short page=h1.15 titles=titles interact=none anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=indep facet=none legend=right sec=none coord=cartesian marginal=none inset=none xlab=short page=h1.15 titles=titles interact=none anim=none
      known wrong: VP-240: the independent layout drops cell rows before the figure title
      known wrong: VP-254: a composition carries no lint scales
      warning: Not enough height for the panels: left out the figure caption, cell x-axis titles, and cell x tick labels.
      ! The panels still have almost no room.
      i Make the plot (or its composition cell) taller to keep them.
      cell-1-plot
        cell-1-plot-background
        cell-1-panel-area
          cell-1-panel-1-1 {layer-1-point-g1, layer-1-point-g2, layer-1-point-g3}
          cell-1-axis-y-2
          cell-1-axis-title-y
          cell-1-legend
      cell-2-plot
        cell-2-plot-background
        cell-2-panel-area
          cell-2-panel-1-1 {layer-1-point-g4, layer-1-point-g5, layer-1-point-g6}
          cell-2-axis-y-2
          cell-2-axis-title-y
          cell-2-legend
      pan: cell-1-panel-1-1, cell-2-panel-1-1
      text <root>: A title | A subtitle
      text cell-1-axis-title-y: mpg
      text cell-1-legend: cyl_f | 4 | 6 | 8
      text cell-2-axis-title-y: qsec
      text cell-2-legend: cyl_f | 4 | 6 | 8
      model cell-1-plot-background (no meta)
      model cell-1-panel-1-1 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
      model cell-1-legend (no meta)
      model cell-2-plot-background (no meta)
      model cell-2-panel-1-1 cell=cell-2 cartesian=TRUE
        x: continuous identity aes=x data=[52, 335] grid=TRUE/TRUE
        y: continuous identity aes=y data=[14.5, 22.9] grid=TRUE/TRUE
      model cell-2-legend (no meta)
      lint scales: none

# case 75: container=hconcat facet=none legend=right sec=none coord=cartesian marginal=none inset=none xlab=short page=mid titles=titles interact=none anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=hconcat facet=none legend=right sec=none coord=cartesian marginal=none inset=none xlab=short page=mid titles=titles interact=none anim=none
      known wrong: VP-254: a composition carries no lint scales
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
      model cell-1-legend (no meta)
      model cell-2-panel-1-1 cell=cell-2 cartesian=TRUE
        x: continuous identity aes=x data=[52, 335] grid=TRUE/TRUE
        y: continuous identity aes=y data=[14.5, 22.9] grid=TRUE/TRUE
      model cell-2-legend (no meta)
      lint scales: none

# case 76: container=fallback facet=none legend=bottom sec=none coord=cartesian marginal=none inset=none xlab=short page=mid titles=titles interact=none anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=fallback facet=none legend=bottom sec=none coord=cartesian marginal=none inset=none xlab=short page=mid titles=titles interact=none anim=none
      known wrong: VP-239: a bottom legend is never dropped on a short page
      known wrong: VP-240: the independent layout drops cell rows before the figure title
      known wrong: VP-254: a composition carries no lint scales
      warning: Not enough height for the panels: left out the cell x-axis titles and cell x tick labels.
      ! The panels still have almost no room.
      i Make the plot (or its composition cell) taller to keep them.
      cell-1-plot
        cell-1-plot-background
        cell-1-panel-area
          cell-1-panel-1-1 {layer-1-point-g1, layer-1-point-g2, layer-1-point-g3}
          cell-1-axis-y-1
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
          cell-2-legend
      pan: cell-1-panel-1-1, cell-2-panel-1-1, cell-2-panel-1-2, cell-2-panel-2-1
      text <root>: A title | A subtitle | A caption
      text cell-1-axis-title-y: mpg
      text cell-1-legend: cyl_f | 4 | 6 | 8
      text cell-2-strip-1-1: 3
      text cell-2-strip-1-2: 4
      text cell-2-strip-2-1: 5
      text cell-2-axis-title-y: qsec
      text cell-2-legend: cyl_f | 4 | 6 | 8
      model cell-1-plot-background (no meta)
      model cell-1-panel-1-1 cell=cell-1 cartesian=TRUE
        x: continuous identity aes=x data=[1.513, 5.424] grid=TRUE/TRUE
        y: continuous identity aes=y data=[10.4, 33.9] grid=TRUE/TRUE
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
      model cell-2-strip-1-1 (no meta)
      model cell-2-strip-1-2 (no meta)
      model cell-2-strip-2-1 (no meta)
      model cell-2-legend (no meta)
      lint scales: none

# case 77: container=hconcat facet=none legend=right sec=none coord=cartesian marginal=none inset=none xlab=xlong page=tall titles=none interact=none anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=hconcat facet=none legend=right sec=none coord=cartesian marginal=none inset=none xlab=xlong page=tall titles=none interact=none anim=none
      known wrong: VP-237: thinned x labels collide with neighbouring panels or cells
      known wrong: VP-254: a composition carries no lint scales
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
      model cell-1-legend (no meta)
      model cell-2-panel-1-1 cell=cell-2 cartesian=TRUE
        x: continuous identity aes=x data=[52, 335] grid=TRUE/TRUE
        y: continuous identity aes=y data=[14.5, 22.9] grid=TRUE/TRUE
      model cell-2-legend (no meta)
      lint scales: none

# case 78: container=single facet=wrap legend=right sec=none coord=cartesian marginal=none inset=none xlab=xlong page=tall titles=none interact=none anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=single facet=wrap legend=right sec=none coord=cartesian marginal=none inset=none xlab=xlong page=tall titles=none interact=none anim=none
      known wrong: VP-237: thinned x labels collide with neighbouring panels or cells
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
      model strip-1-1 (no meta)
      model strip-1-2 (no meta)
      model strip-2-1 (no meta)
      model legend (no meta)
      lint scales: color(3)

# ink: an SVG hash per case (macOS only)

    Code
      cat(paste(lm_ids, hashes), sep = "\n")
    Output
      case 01 8498a3f2714758d1742edf72e039f541
      case 02 c00f8f7462e708805c81ab50ee58080b
      case 03 1f178c51efcd4794a6ee4d4293c91d8d
      case 04 aaee58419813fe40ea8e3661ec13ee56
      case 05 747e2acb6de373e78272be52f9ebfce9
      case 06 4763df85181b3eea3b5bee8b7a74593c
      case 07 2a9af0cfe55a751c480209bf43cf08dc
      case 08 b46a837699c61d2a6d7566eb812eb4d4
      case 09 0d555fbe8d1ec20c7eeaa9300f2c6b14
      case 10 05f17d1aba776a779aa3cd191debd1ab
      case 11 09156da99357903a78d4caaa1947698b
      case 12 cc3076e3c175d4816e25f2e36f49ce7a
      case 13 40fa0db9d66f9ce46756e9c47031158d
      case 14 6061ac6f4155dd25eb5087259411c1a6
      case 15 235428a711883ba1a1b53d76ed9e0acb
      case 16 89a18afee565940ee4570eb5b8edf9d3
      case 17 698deb3fc8bdf87658c2591e8cf40e18
      case 18 375df024f8b5ac4e3621e151ee298584
      case 19 aca00e0fd77d74ee9bd4caa927f85171 08a03b4641c93b5ff3762675d1010941
      case 20 3a151dc8c0725a3d7ffd9d04bde53e37
      case 21 cca51aecabae2929e0a7c42f19fe9ce3
      case 22 f829efa7577fcb9c5098b8f5ea11dd20
      case 23 85b36910c3dbbc511b507252294a8262
      case 24 eaa68613375e608cdbe2e8007a7b91d6
      case 25 c67e1b25408340d172c33af48e616491
      case 26 5d69a8da358aba1e2d334089475933c4
      case 27 96da39d9ecb6daafbdc010f74e868b71
      case 28 3a629ae2c2d046f31c0ce5efbe3e6c5e
      case 29 6abaf6abc12aaa029fdc5b7f7afc438d
      case 30 2beb4d4aa21e5245b226a2743681847f
      case 31 fef5d326802e07086b31b8424534482e
      case 32 00bbc728147ba08628a685ee22209575
      case 33 ace73b32470ddf4dc952c2714c1d02e9
      case 34 d3ca8cb4d75ed0bc593b0b2a7d474971
      case 35 2637c681038410a952aca4cba8311f5c
      case 36 f2959dbd45d06b4c649e2aeafadf6b52 cb3639c38301290d404d72c60fefdba0
      case 37 f36c0faa780e7e389fa669bfa8156525
      case 38 5e5a98a403afdf81bb743705993cc245 b07334d5c07f1955419e1262a1a0773e
      case 39 cb2663338428d355fa60e580204b4e19 0d1eb7b9884f39928a47c1e3dff0c5b0
      case 40 f0c411c85b5c1d1bd345c045b9446402
      case 41 87c8178e2d02613ea78eecc8f62ba83f
      case 42 af74b5b13ee808ba35404a772675860e 556ba6952423472c597a8fa3b99887a1
      case 43 90fce417ad7cba50a18c1851654944fc
      case 44 13b61804836fc0a30111cd137f6d3ef7
      case 45 e59ee96ef50214da32a3d87be6c5dc3a
      case 46 501224d18eb3163919711f11b7a95a7b
      case 47 73fd914fb0288340f674529eb67d2e65
      case 48 9f31a772fdb56ae06b3df5334e68dd2b
      case 49 7742e5ff16ad59fbc07a2dc9a0118ae6
      case 50 53f1844f837a0850af442760c6089f6d
      case 51 f029f46b6a636896e5effc8fae725147
      case 52 db74016081a7322b9e3f8174777bce98
      case 53 20c44ebe8aa3f5cf77f8666b041603d2
      case 54 11f45573b3d85b72fc2b67d7b2d38bf0 8c39e84c4b61185495c84527fc260e1b
      case 55 c71efa9b5d4677cf78fdb8518f1dc4b2
      case 56 8b97a90e6a05eea4489f2611c0518288 a8be5dafb7bbaa96e9153c3fec20d759
      case 57 3d7d876d11964c705bee2faef98edb07
      case 58 0a93a96fe9e638e273912f54bfc75bf7
      case 59 ac52697d80b48dc272b7cdff41a77230
      case 60 b39a0e49b9645d08b67a672777026f52
      case 61 e5f8b7fd6620dffb28df100bbbdebb32 af5ec61c6c453b1b451c5df41824e4dd
      case 62 4cc83561691f175865e2271de8d802a1 d1a8cbde96a6bda089529d53879d7807
      case 63 error
      case 64 error
      case 65 error
      case 66 error
      case 67 error
      case 68 error
      case 69 error
      case 70 error
      case 71 error
      case 72 56ffb2bb25675a48802e3f5ee6555f6e
      case 73 900812029761a42ed748af8ddf31f9b3
      case 74 08df4a84d5954aee12713052f9c3ebae
      case 75 3df49086ab608c11e2fe63157df1a24f
      case 76 d34c5644e7052c74333718c21f06a275
      case 77 882fe43207f753c0fe1f89a753828924
      case 78 f7923106d3b8e271ec024ed01903d920
      case 79 becaa1b0ae782f14a8c45fa367976148
      case 80 d67dd4c4e3d644a6e09cc1ecb5a9c69a
      case 81 4c4b6858117b006e21e1f2862b697485
      case 82 ff2e334d47bcd88439f32135b9e03c66
      case 83 2b49ac7dad624f4dc6849882dfc0c8ed
      case 84 abd1eaea0e27cac6ef67bc790a4086e9
      case 85 2cdcb6519be0c9bab07deaba90d05495
      case 86 error
      case 87 93467a839b9246e52736dff167c8abeb
      case 88 e20b0c1b545149f99b9089abe7c25164 b0c3cb3b9528c21409c4d90229b1c106
      case 89 e7489688c4703a77aaf68a4e1ba0c93d
      case 90 9fcce398a472ade899183c48c7122873
      case 91 8639ea453c8180ce3a90919a9e24ef6b
      case 92 5617507a26bb80267a05dab61ab6d8a9
      case 93 efff4e29e66bf375bfc78d9703099763
      case 94 001dbfd968637607cc4421f5ddabd1b3

