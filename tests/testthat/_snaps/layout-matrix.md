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
      lint scales: color(3)

# case 02: container=single facet=wrap legend=right sec=x coord=fixed marginal=none inset=panel xlab=long page=short titles=titles interact=keys anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=single facet=wrap legend=right sec=x coord=fixed marginal=none inset=panel xlab=long page=short titles=titles interact=keys anim=none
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
          inset-1
            cell-1-inset-1-plot
              cell-1-inset-1-plot-background
              cell-1-inset-1-panel-area
                cell-1-inset-1-panel-1-1 {layer-1-bar-g9}
                cell-1-inset-1-axis-y-2
                cell-1-inset-1-axis-x-3
                cell-1-inset-1-axis-title-y
                cell-1-inset-1-axis-title-x
      key cell-1 (32)
      key legend:color (3)
      lint scales: none

# case 03: container=single facet=grid legend=bottom sec=y coord=sf marginal=none inset=plot xlab=short page=narrow titles=tags interact=selection anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=single facet=grid legend=bottom sec=y coord=sf marginal=none inset=plot xlab=short page=narrow titles=tags interact=selection anim=none
      known wrong: VP-238: the inset (title and x title) is not laid out on its box
      known wrong: VP-239: a too-narrow page is not handled
      known wrong: VP-254: a composition carries no lint scales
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
          cell-1-axis-x-3
          cell-1-axis-x-5
          cell-1-axis-x-7
          cell-1-axis-y2-3
          cell-1-axis-y2-5
          cell-1-strip-col-1
          cell-1-strip-col-2
          cell-1-strip-col-3
          cell-1-strip-row-1
          cell-1-strip-row-2
          cell-1-axis-title-y
          cell-1-axis-title-x
          cell-1-legend
          inset-1
            cell-1-inset-1-plot
              cell-1-inset-1-plot-background
              cell-1-inset-1-panel-area
                cell-1-inset-1-panel-1-1 {layer-1-bar-g25}
                cell-1-inset-1-axis-y-2
                cell-1-inset-1-axis-x-3
                cell-1-inset-1-axis-title-y
                cell-1-inset-1-axis-title-x
      key cell-1:p1-1:l1 (4)
      key cell-1:p1-2:l1 (4)
      key cell-1:p1-3:l1 (4)
      key cell-1:p2-1:l1 (4)
      key cell-1:p2-2:l1 (4)
      key cell-1:p2-3:l1 (4)
      key legend:color (3)
      lint scales: none

# case 04: container=hconcat facet=none legend=right sec=y coord=cartesian marginal=none inset=panel xlab=long page=narrow titles=none interact=tooltip anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=hconcat facet=none legend=right sec=y coord=cartesian marginal=none inset=panel xlab=long page=narrow titles=none interact=tooltip anim=none
      known wrong: VP-237: thinned x labels collide with neighbouring panels or cells
      known wrong: VP-238: the inset (title and x title) is not laid out on its box
      known wrong: VP-239: a too-narrow page is not handled
      known wrong: VP-246: the inset wrapper viewport 'inset-1' is not scoped by cell
      known wrong: VP-254: a composition carries no lint scales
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
          inset-1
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
          cell-2-axis-y2-1
          cell-2-axis-title-y
          cell-2-axis-title-x
          cell-2-legend
      key cell-1:p1-1:l1 (32)
      key cell-2:p1-1:l1 (32)
      key legend:color (6)
      lint scales: none

# case 05: container=hconcat facet=wrap legend=none sec=both coord=sf marginal=none inset=none xlab=long page=normal titles=tags interact=keys anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=hconcat facet=wrap legend=none sec=both coord=sf marginal=none inset=none xlab=long page=normal titles=tags interact=keys anim=none
      known wrong: VP-237: thinned x labels collide with neighbouring panels or cells
      known wrong: VP-249: secondary x labels never thin
      known wrong: VP-254: a composition carries no lint scales
      cell-1-plot
        cell-1-plot-background
        cell-1-panel-area
          cell-1-panel-1-1 {layer-1-sf-g1, layer-1-sf-g2, layer-1-sf-g3, layer-1-sf-g4, layer-1-sf-g5, layer-1-sf-g6, layer-1-sf-g7, layer-1-sf-g8}
          cell-1-panel-1-2 {layer-1-sf-g9, layer-1-sf-g10, layer-1-sf-g11, layer-1-sf-g12, layer-1-sf-g13, layer-1-sf-g14, layer-1-sf-g15, layer-1-sf-g16}
          cell-1-panel-2-1 {layer-1-sf-g17, layer-1-sf-g18, layer-1-sf-g19, layer-1-sf-g20, layer-1-sf-g21, layer-1-sf-g22, layer-1-sf-g23, layer-1-sf-g24}
          cell-1-axis-y-4
          cell-1-axis-y-7
          cell-1-axis-x-3
          cell-1-axis-x-5
          cell-1-axis-y2-4
          cell-1-axis-y2-7
          cell-1-axis-x2-3
          cell-1-axis-x2-5
          cell-1-strip-1-1
          cell-1-strip-1-2
          cell-1-strip-2-1
          cell-1-axis-title-y
          cell-1-axis-title-x
          cell-1-axis-title-x2
      cell-2-plot
        cell-2-plot-background
        cell-2-panel-area
          cell-2-panel-1-1 {layer-1-sf-g25, layer-1-sf-g26, layer-1-sf-g27, layer-1-sf-g28, layer-1-sf-g29, layer-1-sf-g30, layer-1-sf-g31, layer-1-sf-g32, layer-1-sf-g33, layer-1-sf-g34, layer-1-sf-g35, layer-1-sf-g36, layer-1-sf-g37, layer-1-sf-g38, layer-1-sf-g39, layer-1-sf-g40, layer-1-sf-g41, layer-1-sf-g42, layer-1-sf-g43, layer-1-sf-g44, layer-1-sf-g45, layer-1-sf-g46, layer-1-sf-g47, layer-1-sf-g48}
          cell-2-axis-y-3
          cell-2-axis-x-3
          cell-2-axis-y2-3
          cell-2-axis-x2-3
          cell-2-axis-title-y
          cell-2-axis-title-x
          cell-2-axis-title-x2
      key cell-1 (24)
      key cell-2 (24)
      lint scales: none

# case 06: container=hconcat facet=grid legend=inside sec=none coord=flip marginal=none inset=panel xlab=short page=short titles=titles interact=none anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=hconcat facet=grid legend=inside sec=none coord=flip marginal=none inset=panel xlab=short page=short titles=titles interact=none anim=none
      known wrong: VP-238: the inset (title and x title) is not laid out on its box
      known wrong: VP-240: the independent layout drops cell rows before the figure title
      known wrong: VP-246: the inset wrapper viewport 'inset-1' is not scoped by cell
      known wrong: VP-254: a composition carries no lint scales
      warning: Not enough height for the panels: left out the cell horizontal axis titles and cell horizontal tick labels.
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
          cell-1-legend-inside-anchor
            cell-1-legend
          inset-1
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
          cell-2-axis-y-2
          cell-2-axis-title-y
          cell-2-legend-inside-anchor
            cell-2-legend
      lint scales: none

# case 07: container=vconcat facet=none legend=bottom sec=x coord=cartesian marginal=none inset=plot xlab=long page=short titles=none interact=selection anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=vconcat facet=none legend=bottom sec=x coord=cartesian marginal=none inset=plot xlab=long page=short titles=none interact=selection anim=none
      known wrong: VP-238: the inset (title and x title) is not laid out on its box
      known wrong: VP-239: a bottom legend is never dropped on a short page
      known wrong: VP-240: the independent layout drops cell rows before the figure title
      known wrong: VP-246: the inset wrapper viewport 'inset-1' is not scoped by cell
      known wrong: VP-249: secondary x labels never thin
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
          cell-1-legend
          inset-1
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
          cell-2-axis-title-y
          cell-2-legend
      key cell-1:p1-1:l1 (32)
      key cell-2:p1-1:l1 (32)
      key legend:color (6)
      lint scales: none

# case 08: container=vconcat facet=wrap legend=inside sec=y coord=fixed marginal=none inset=none xlab=short page=narrow titles=titles interact=tooltip anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=vconcat facet=wrap legend=inside sec=y coord=fixed marginal=none inset=none xlab=short page=narrow titles=titles interact=tooltip anim=none
      known wrong: VP-239: a too-narrow page is not handled
      known wrong: VP-254: a composition carries no lint scales
      warning: Not enough height for the panels: left out the cell x-axis titles.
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
          cell-1-axis-y2-2
          cell-1-axis-y2-5
          cell-1-strip-1-1
          cell-1-strip-1-2
          cell-1-strip-2-1
          cell-1-axis-title-y
          cell-1-legend-inside-anchor
            cell-1-legend
      cell-2-plot
        cell-2-plot-background
        cell-2-panel-area
          cell-2-panel-1-1 {layer-1-point-g9, layer-1-point-g10, layer-1-point-g11}
          cell-2-axis-y-1
          cell-2-axis-x-3
          cell-2-axis-y2-1
          cell-2-axis-title-y
          cell-2-axis-title-x
          cell-2-legend-inside-anchor
            cell-2-legend
      key cell-1:p1-1:l1 (15)
      key cell-1:p1-2:l1 (12)
      key cell-1:p2-1:l1 (5)
      key cell-2:p1-1:l1 (32)
      key legend:color (6)
      lint scales: none

# case 09: container=vconcat facet=grid legend=none sec=x coord=fixed marginal=none inset=none xlab=short page=normal titles=tags interact=tooltip anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=vconcat facet=grid legend=none sec=x coord=fixed marginal=none inset=none xlab=short page=normal titles=tags interact=tooltip anim=none
      known wrong: VP-254: a composition carries no lint scales
      warning: Not enough height for the panels: left out the cell secondary x axes.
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
          cell-1-axis-x-3
          cell-1-axis-x-5
          cell-1-axis-x-7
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
          cell-2-axis-y-3
          cell-2-axis-x-3
          cell-2-axis-x2-3
          cell-2-axis-title-y
          cell-2-axis-title-x
          cell-2-axis-title-x2
      key cell-1:p1-1:l1 (15)
      key cell-1:p1-2:l1 (4)
      key cell-1:p2-2:l1 (8)
      key cell-1:p2-3:l1 (5)
      key cell-2:p1-1:l1 (32)
      lint scales: none

# case 10: container=indep facet=none legend=inside sec=both coord=cartesian marginal=none inset=plot xlab=short page=normal titles=titles interact=keys anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=indep facet=none legend=inside sec=both coord=cartesian marginal=none inset=plot xlab=short page=normal titles=titles interact=keys anim=none
      known wrong: VP-238: the inset (title and x title) is not laid out on its box
      known wrong: VP-246: the inset wrapper viewport 'inset-1' is not scoped by cell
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
          inset-1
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
          cell-2-axis-y-3
          cell-2-axis-x-3
          cell-2-axis-y2-3
          cell-2-axis-x2-3
          cell-2-axis-title-y
          cell-2-axis-title-x
          cell-2-axis-title-x2
          cell-2-legend-inside-anchor
            cell-2-legend
      key cell-1 (32)
      key cell-2 (32)
      key legend:color (6)
      lint scales: none

# case 11: container=indep facet=wrap legend=bottom sec=none coord=polar marginal=none inset=none xlab=long page=short titles=tags interact=none anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=indep facet=wrap legend=bottom sec=none coord=polar marginal=none inset=none xlab=long page=short titles=tags interact=none anim=none
      known wrong: VP-237: thinned x labels collide with neighbouring panels or cells
      known wrong: VP-239: a bottom legend is never dropped on a short page
      known wrong: VP-240: the independent layout drops cell rows before the figure title
      known wrong: VP-254: a composition carries no lint scales
      cell-1-plot
        cell-1-plot-background
        cell-1-panel-area
          cell-1-panel-1-1 {layer-1-point-g1, layer-1-point-g2, layer-1-point-g3}
          cell-1-panel-1-2 {layer-1-point-g4, layer-1-point-g5}
          cell-1-panel-2-1 {layer-1-point-g6, layer-1-point-g7, layer-1-point-g8}
          cell-1-strip-1-1
          cell-1-strip-1-2
          cell-1-strip-2-1
          cell-1-legend
      cell-2-plot
        cell-2-plot-background
        cell-2-panel-area
          cell-2-panel-1-1 {layer-1-point-g9, layer-1-point-g10, layer-1-point-g11}
          cell-2-legend
      lint scales: none

# case 12: container=indep facet=grid legend=right sec=both coord=fixed marginal=none inset=panel xlab=short page=normal titles=none interact=selection anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=indep facet=grid legend=right sec=both coord=fixed marginal=none inset=panel xlab=short page=normal titles=none interact=selection anim=none
      known wrong: VP-238: the inset (title and x title) is not laid out on its box
      known wrong: VP-246: the inset wrapper viewport 'inset-1' is not scoped by cell
      known wrong: VP-254: a composition carries no lint scales
      cell-1-plot
        cell-1-plot-background
        cell-1-panel-area
          cell-1-panel-1-1 {layer-1-point-g1, layer-1-point-g2, layer-1-point-g3}
          cell-1-panel-1-2 {layer-1-point-g4, layer-1-point-g5}
          cell-1-panel-1-3
          cell-1-panel-2-1
          cell-1-panel-2-2 {layer-1-point-g6, layer-1-point-g7}
          cell-1-panel-2-3 {layer-1-point-g8, layer-1-point-g9, layer-1-point-g10}
          cell-1-axis-y-4
          cell-1-axis-y-6
          cell-1-axis-x-3
          cell-1-axis-x-5
          cell-1-axis-x-7
          cell-1-axis-y2-4
          cell-1-axis-y2-6
          cell-1-axis-x2-3
          cell-1-axis-x2-5
          cell-1-axis-x2-7
          cell-1-strip-col-1
          cell-1-strip-col-2
          cell-1-strip-col-3
          cell-1-strip-row-1
          cell-1-strip-row-2
          cell-1-axis-title-y
          cell-1-axis-title-x
          cell-1-axis-title-x2
          cell-1-legend
          inset-1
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
          cell-2-axis-y-3
          cell-2-axis-x-3
          cell-2-axis-y2-3
          cell-2-axis-x2-3
          cell-2-axis-title-y
          cell-2-axis-title-x
          cell-2-axis-title-x2
          cell-2-legend
      key cell-1:p1-1:l1 (15)
      key cell-1:p1-2:l1 (4)
      key cell-1:p2-2:l1 (8)
      key cell-1:p2-3:l1 (5)
      key cell-2:p1-1:l1 (32)
      key legend:color (6)
      lint scales: none

# case 13: container=nested facet=none legend=collect sec=none coord=fixed marginal=none inset=plot xlab=short page=narrow titles=tags interact=none anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=nested facet=none legend=collect sec=none coord=fixed marginal=none inset=plot xlab=short page=narrow titles=tags interact=none anim=none
      known wrong: VP-238: the inset (title and x title) is not laid out on its box
      known wrong: VP-239: a too-narrow page is not handled
      known wrong: VP-246: the inset wrapper viewport 'inset-1' is not scoped by cell
      known wrong: VP-254: a composition carries no lint scales
      cell-1-plot
        cell-1-plot-background
        cell-1-panel-area
          cell-1-panel-1-1 {layer-1-point-g1, layer-1-point-g2, layer-1-point-g3}
          cell-1-axis-y-1
          cell-1-axis-x-3
          cell-1-axis-title-y
          cell-1-axis-title-x
          cell-1-legend
          inset-1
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
          cell-2-legend
      cell-3-plot
        cell-3-plot-background
        cell-3-panel-area
          cell-3-panel-1-1 {layer-1-point-g8, layer-1-point-g9, layer-1-point-g10}
          cell-3-axis-y-1
          cell-3-axis-x-3
          cell-3-axis-title-y
          cell-3-axis-title-x
          cell-3-legend
      cell-4-plot
        cell-4-plot-background
        cell-4-panel-area
          cell-4-panel-1-1 {layer-1-point-g11, layer-1-point-g12, layer-1-point-g13}
          cell-4-axis-y-1
          cell-4-axis-x-3
          cell-4-axis-title-y
          cell-4-axis-title-x
          cell-4-legend
      lint scales: none

# case 14: container=nested facet=wrap legend=nested_collect sec=x coord=cartesian marginal=none inset=none xlab=long page=normal titles=none interact=selection anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=nested facet=wrap legend=nested_collect sec=x coord=cartesian marginal=none inset=none xlab=long page=normal titles=none interact=selection anim=none
      known wrong: VP-237: thinned x labels collide with neighbouring panels or cells
      known wrong: VP-244: each nested composition names its collected legend 'legend'
      known wrong: VP-249: secondary x labels never thin
      known wrong: VP-254: a composition carries no lint scales
      warning: Not enough height for the panels: left out the cell secondary x axes.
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
          cell-1-axis-x-3
          cell-1-axis-x-5
          cell-1-strip-1-1
          cell-1-strip-1-2
          cell-1-strip-2-1
          cell-1-axis-title-y
          cell-1-axis-title-x
      cell-2-plot
        cell-2-plot-background
        cell-2-panel-area
          cell-2-panel-1-1 {layer-1-point-g9, layer-1-point-g10, layer-1-point-g11}
          cell-2-axis-y-3
          cell-2-axis-x-3
          cell-2-axis-x2-3
          cell-2-axis-title-y
          cell-2-axis-title-x
          cell-2-axis-title-x2
      legend
      cell-3-panel-1-1 {layer-1-point-g12, layer-1-point-g13, layer-1-point-g14}
      cell-3-axis-y-6
      cell-3-axis-x-3
      cell-3-axis-x2-3
      cell-3-axis-title-y
      cell-3-axis-title-x
      cell-3-axis-title-x2
      cell-4-panel-1-1 {layer-1-point-g15, layer-1-point-g16, layer-1-point-g17}
      cell-4-axis-y-16
      cell-4-axis-x-3
      cell-4-axis-x2-3
      cell-4-axis-title-y
      cell-4-axis-title-x
      cell-4-axis-title-x2
      key cell-1:p1-1:l1 (15)
      key cell-1:p1-2:l1 (12)
      key cell-1:p2-1:l1 (5)
      key cell-2:p1-1:l1 (32)
      key cell-3:p1-1:l1 (32)
      key cell-4:p1-1:l1 (32)
      key legend:color (6)
      lint scales: none

# case 15: container=nested facet=grid legend=none sec=y coord=cartesian marginal=none inset=panel xlab=long page=short titles=titles interact=keys anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=nested facet=grid legend=none sec=y coord=cartesian marginal=none inset=panel xlab=long page=short titles=titles interact=keys anim=none
      known wrong: VP-237: thinned x labels collide with neighbouring panels or cells
      known wrong: VP-238: the inset (title and x title) is not laid out on its box
      known wrong: VP-240: the independent layout drops cell rows before the figure title
      known wrong: VP-246: the inset wrapper viewport 'inset-1' is not scoped by cell
      known wrong: VP-254: a composition carries no lint scales
      warning: Not enough height for the panels: left out the cell x-axis titles and cell x tick labels.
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
          inset-1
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
      key cell-1 (32)
      key cell-2 (32)
      key cell-3 (32)
      key cell-4 (32)
      lint scales: none

# case 16: container=vtable facet=none legend=right sec=none coord=cartesian marginal=none inset=none xlab=short page=normal titles=none interact=none anim=none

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
      lint scales: none

# case 17: container=as_mark facet=none legend=none sec=none coord=flip marginal=none inset=none xlab=long page=narrow titles=none interact=keys anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=as_mark facet=none legend=none sec=none coord=flip marginal=none inset=none xlab=long page=narrow titles=none interact=keys anim=none
      known wrong: VP-239: a too-narrow page is not handled
      known wrong: NEW-1: a plot drawn as a mark has unscoped viewport names and keys
      plot
        plot-background
        panel-area
          panel-1-1 {layer-1-point-g1}
          panel-1-1-overlay
            plot
              plot-background
              panel-area
                panel-1-1 {layer-1-point-g2, layer-1-point-g3, layer-1-point-g4}
                axis-y-1
                axis-x-3
                axis-title-y
                axis-title-x
          axis-y-1
          axis-x-3
          axis-title-y
          axis-title-x
      key <bare> (32)
      lint scales: none

# case 18: container=as_mark facet=wrap legend=right sec=x coord=sf marginal=none inset=none xlab=short page=short titles=titles interact=none anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=as_mark facet=wrap legend=right sec=x coord=sf marginal=none inset=none xlab=short page=short titles=titles interact=none anim=none
      known wrong: NEW-1: a plot drawn as a mark has unscoped viewport names and keys
      warning: Not enough height for the panels: left out the caption, subtitle, title, secondary x axis, x-axis title, and x tick labels.
      i Make the plot (or its composition cell) taller to keep them.
      plot
        plot-background
        panel-area
          panel-1-1 {layer-1-point-g1}
          panel-1-1-overlay
            plot
              plot-background
              panel-area
                panel-1-1 {layer-1-sf-g2}
                panel-1-2 {layer-1-sf-g3}
                panel-2-1 {layer-1-sf-g4}
                axis-y-2
                axis-y-5
                strip-1-1
                strip-1-2
                strip-2-1
                axis-title-y
                legend
          axis-y-2
          axis-x-3
          axis-title-y
          axis-title-x
      lint scales: none

# case 19: container=as_mark facet=grid legend=bottom sec=both coord=fixed marginal=none inset=none xlab=short page=normal titles=titles interact=tooltip anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=as_mark facet=grid legend=bottom sec=both coord=fixed marginal=none inset=none xlab=short page=normal titles=titles interact=tooltip anim=none
      known wrong: NEW-1: a plot drawn as a mark has unscoped viewport names and keys
      plot
        plot-background
        panel-area
          panel-1-1 {layer-1-point-g1}
          panel-1-1-overlay
            plot
              plot-background
              panel-area
                panel-1-1 {layer-1-point-g2, layer-1-point-g3, layer-1-point-g4}
                panel-1-2 {layer-1-point-g5, layer-1-point-g6}
                panel-1-3
                panel-2-1
                panel-2-2 {layer-1-point-g7, layer-1-point-g8}
                panel-2-3 {layer-1-point-g9, layer-1-point-g10, layer-1-point-g11}
                axis-y-6
                axis-y-8
                axis-x-3
                axis-x-5
                axis-x-7
                axis-y2-6
                axis-y2-8
                axis-x2-3
                axis-x2-5
                axis-x2-7
                strip-col-1
                strip-col-2
                strip-col-3
                strip-row-1
                strip-row-2
                axis-title-y
                axis-title-x
                axis-title-x2
                legend
          axis-y-2
          axis-x-3
          axis-title-y
          axis-title-x
      key legend:color (3)
      key p1-1:l1 (15)
      key p1-2:l1 (4)
      key p2-2:l1 (8)
      key p2-3:l1 (5)
      lint scales: none

# case 20: container=single facet=none legend=inside sec=x coord=sf marginal=none inset=panel xlab=long page=narrow titles=none interact=tooltip anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=single facet=none legend=inside sec=x coord=sf marginal=none inset=panel xlab=long page=narrow titles=none interact=tooltip anim=none
      known wrong: VP-238: the inset (title and x title) is not laid out on its box
      known wrong: VP-239: a too-narrow page is not handled
      known wrong: VP-249: secondary x labels never thin
      known wrong: VP-254: a composition carries no lint scales
      cell-1-plot
        cell-1-plot-background
        cell-1-panel-area
          cell-1-panel-1-1 {layer-1-sf-g1, layer-1-sf-g2, layer-1-sf-g3, layer-1-sf-g4, layer-1-sf-g5, layer-1-sf-g6, layer-1-sf-g7, layer-1-sf-g8, layer-1-sf-g9, layer-1-sf-g10, layer-1-sf-g11, layer-1-sf-g12, layer-1-sf-g13, layer-1-sf-g14, layer-1-sf-g15, layer-1-sf-g16, layer-1-sf-g17, layer-1-sf-g18, layer-1-sf-g19, layer-1-sf-g20, layer-1-sf-g21, layer-1-sf-g22, layer-1-sf-g23, layer-1-sf-g24}
          cell-1-axis-y-3
          cell-1-axis-x-3
          cell-1-axis-x2-3
          cell-1-axis-title-y
          cell-1-axis-title-x
          cell-1-axis-title-x2
          cell-1-legend-inside-anchor
            cell-1-legend
          inset-1
            cell-1-inset-1-plot
              cell-1-inset-1-plot-background
              cell-1-inset-1-panel-area
                cell-1-inset-1-panel-1-1 {layer-1-bar-g25}
                cell-1-inset-1-axis-y-2
                cell-1-inset-1-axis-x-3
                cell-1-inset-1-axis-title-y
                cell-1-inset-1-axis-title-x
      key cell-1:p1-1:l1 (24)
      key legend:color (3)
      lint scales: none

# case 21: container=hconcat facet=none legend=bottom sec=x coord=fixed marginal=none inset=panel xlab=short page=normal titles=tags interact=keys anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=hconcat facet=none legend=bottom sec=x coord=fixed marginal=none inset=panel xlab=short page=normal titles=tags interact=keys anim=none
      known wrong: VP-238: the inset (title and x title) is not laid out on its box
      known wrong: VP-246: the inset wrapper viewport 'inset-1' is not scoped by cell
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
          inset-1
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
          cell-2-axis-y-3
          cell-2-axis-x-3
          cell-2-axis-x2-3
          cell-2-axis-title-y
          cell-2-axis-title-x
          cell-2-axis-title-x2
          cell-2-legend
      key cell-1 (32)
      key cell-2 (32)
      key legend:color (6)
      lint scales: none

# case 22: container=hconcat facet=wrap legend=collect sec=x coord=cartesian marginal=none inset=plot xlab=long page=normal titles=none interact=selection anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=hconcat facet=wrap legend=collect sec=x coord=cartesian marginal=none inset=plot xlab=long page=normal titles=none interact=selection anim=none
      known wrong: VP-237: thinned x labels collide with neighbouring panels or cells
      known wrong: VP-238: the inset (title and x title) is not laid out on its box
      known wrong: VP-246: the inset wrapper viewport 'inset-1' is not scoped by cell
      known wrong: VP-249: secondary x labels never thin
      known wrong: VP-254: a composition carries no lint scales
      legend
      cell-1-plot
        cell-1-plot-background
        cell-1-panel-area
          cell-1-panel-1-1 {layer-1-point-g1, layer-1-point-g2, layer-1-point-g3}
          cell-1-panel-1-2 {layer-1-point-g4, layer-1-point-g5}
          cell-1-panel-2-1 {layer-1-point-g6, layer-1-point-g7, layer-1-point-g8}
          cell-1-axis-y-4
          cell-1-axis-y-7
          cell-1-axis-x-3
          cell-1-axis-x-5
          cell-1-axis-x2-3
          cell-1-axis-x2-5
          cell-1-strip-1-1
          cell-1-strip-1-2
          cell-1-strip-2-1
          cell-1-axis-title-y
          cell-1-axis-title-x
          cell-1-axis-title-x2
          inset-1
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
          cell-2-axis-y-3
          cell-2-axis-x-3
          cell-2-axis-x2-3
          cell-2-axis-title-y
          cell-2-axis-title-x
          cell-2-axis-title-x2
      key cell-1:p1-1:l1 (15)
      key cell-1:p1-2:l1 (12)
      key cell-1:p2-1:l1 (5)
      key cell-2:p1-1:l1 (32)
      key legend:color (3)
      lint scales: none

# case 23: container=vconcat facet=none legend=right sec=none coord=polar marginal=none inset=panel xlab=short page=normal titles=none interact=keys anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=vconcat facet=none legend=right sec=none coord=polar marginal=none inset=panel xlab=short page=normal titles=none interact=keys anim=none
      known wrong: VP-238: the inset (title and x title) is not laid out on its box
      known wrong: VP-246: the inset wrapper viewport 'inset-1' is not scoped by cell
      known wrong: VP-254: a composition carries no lint scales
      cell-1-plot
        cell-1-plot-background
        cell-1-panel-area
          cell-1-panel-1-1 {layer-1-point-g1, layer-1-point-g2, layer-1-point-g3}
          cell-1-legend
          inset-1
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
      key cell-1 (32)
      key cell-2 (32)
      key legend:color (6)
      lint scales: none

# case 24: container=vconcat facet=grid legend=collect sec=both coord=sf marginal=none inset=none xlab=short page=short titles=titles interact=none anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=vconcat facet=grid legend=collect sec=both coord=sf marginal=none inset=none xlab=short page=short titles=titles interact=none anim=none
      known wrong: VP-240: the independent layout drops cell rows before the figure title
      known wrong: VP-254: a composition carries no lint scales
      warning: Not enough height for the panels: left out the cell secondary x axes, cell x-axis titles, and cell x tick labels.
      ! The panels still have almost no room.
      i Make the plot (or its composition cell) taller to keep them.
      legend
      cell-1-plot
        cell-1-plot-background
        cell-1-panel-area
          cell-1-panel-1-1 {layer-1-sf-g1}
          cell-1-panel-1-2 {layer-1-sf-g2}
          cell-1-panel-1-3 {layer-1-sf-g3}
          cell-1-panel-2-1 {layer-1-sf-g4}
          cell-1-panel-2-2 {layer-1-sf-g5}
          cell-1-panel-2-3 {layer-1-sf-g6}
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
      cell-2-plot
        cell-2-plot-background
        cell-2-panel-area
          cell-2-panel-1-1 {layer-1-sf-g7, layer-1-sf-g8, layer-1-sf-g9}
          cell-2-axis-y-1
          cell-2-axis-y2-1
          cell-2-axis-title-y
      lint scales: none

# case 25: container=indep facet=none legend=none sec=x coord=sf marginal=none inset=plot xlab=short page=narrow titles=none interact=tooltip anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=indep facet=none legend=none sec=x coord=sf marginal=none inset=plot xlab=short page=narrow titles=none interact=tooltip anim=none
      known wrong: VP-238: the inset (title and x title) is not laid out on its box
      known wrong: VP-239: a too-narrow page is not handled
      known wrong: VP-246: the inset wrapper viewport 'inset-1' is not scoped by cell
      known wrong: VP-254: a composition carries no lint scales
      cell-1-plot
        cell-1-plot-background
        cell-1-panel-area
          cell-1-panel-1-1 {layer-1-sf-g1, layer-1-sf-g2, layer-1-sf-g3, layer-1-sf-g4, layer-1-sf-g5, layer-1-sf-g6, layer-1-sf-g7, layer-1-sf-g8, layer-1-sf-g9, layer-1-sf-g10, layer-1-sf-g11, layer-1-sf-g12, layer-1-sf-g13, layer-1-sf-g14, layer-1-sf-g15, layer-1-sf-g16, layer-1-sf-g17, layer-1-sf-g18, layer-1-sf-g19, layer-1-sf-g20, layer-1-sf-g21, layer-1-sf-g22, layer-1-sf-g23, layer-1-sf-g24}
          cell-1-axis-y-3
          cell-1-axis-x-3
          cell-1-axis-x2-3
          cell-1-axis-title-y
          cell-1-axis-title-x
          cell-1-axis-title-x2
          inset-1
            cell-1-inset-1-plot
              cell-1-inset-1-plot-background
              cell-1-inset-1-panel-area
                cell-1-inset-1-panel-1-1 {layer-1-bar-g25}
                cell-1-inset-1-axis-y-2
                cell-1-inset-1-axis-x-3
                cell-1-inset-1-axis-title-y
                cell-1-inset-1-axis-title-x
      cell-2-plot
        cell-2-plot-background
        cell-2-panel-area
          cell-2-panel-1-1 {layer-1-sf-g26, layer-1-sf-g27, layer-1-sf-g28, layer-1-sf-g29, layer-1-sf-g30, layer-1-sf-g31, layer-1-sf-g32, layer-1-sf-g33, layer-1-sf-g34, layer-1-sf-g35, layer-1-sf-g36, layer-1-sf-g37, layer-1-sf-g38, layer-1-sf-g39, layer-1-sf-g40, layer-1-sf-g41, layer-1-sf-g42, layer-1-sf-g43, layer-1-sf-g44, layer-1-sf-g45, layer-1-sf-g46, layer-1-sf-g47, layer-1-sf-g48, layer-1-sf-g49}
          cell-2-axis-y-3
          cell-2-axis-x-3
          cell-2-axis-x2-3
          cell-2-axis-title-y
          cell-2-axis-title-x
          cell-2-axis-title-x2
      key cell-1:p1-1:l1 (24)
      key cell-2:p1-1:l1 (24)
      lint scales: none

# case 26: container=indep facet=none legend=collect sec=y coord=cartesian marginal=none inset=panel xlab=short page=normal titles=tags interact=none anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=indep facet=none legend=collect sec=y coord=cartesian marginal=none inset=panel xlab=short page=normal titles=tags interact=none anim=none
      known wrong: VP-238: the inset (title and x title) is not laid out on its box
      known wrong: VP-246: the inset wrapper viewport 'inset-1' is not scoped by cell
      known wrong: VP-254: a composition carries no lint scales
      legend
      cell-1-plot
        cell-1-plot-background
        cell-1-panel-area
          cell-1-panel-1-1 {layer-1-point-g1, layer-1-point-g2, layer-1-point-g3}
          cell-1-axis-y-1
          cell-1-axis-x-3
          cell-1-axis-y2-1
          cell-1-axis-title-y
          cell-1-axis-title-x
          inset-1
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
          cell-2-axis-y2-1
          cell-2-axis-title-y
          cell-2-axis-title-x
      lint scales: none

# case 27: container=nested facet=none legend=right sec=both coord=sf marginal=none inset=plot xlab=short page=narrow titles=tags interact=tooltip anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=nested facet=none legend=right sec=both coord=sf marginal=none inset=plot xlab=short page=narrow titles=tags interact=tooltip anim=none
      known wrong: VP-238: the inset (title and x title) is not laid out on its box
      known wrong: VP-239: a too-narrow page is not handled
      known wrong: VP-246: the inset wrapper viewport 'inset-1' is not scoped by cell
      known wrong: VP-254: a composition carries no lint scales
      cell-1-plot
        cell-1-plot-background
        cell-1-panel-area
          cell-1-panel-1-1 {layer-1-sf-g1, layer-1-sf-g2, layer-1-sf-g3, layer-1-sf-g4, layer-1-sf-g5, layer-1-sf-g6, layer-1-sf-g7, layer-1-sf-g8, layer-1-sf-g9, layer-1-sf-g10, layer-1-sf-g11, layer-1-sf-g12, layer-1-sf-g13, layer-1-sf-g14, layer-1-sf-g15, layer-1-sf-g16, layer-1-sf-g17, layer-1-sf-g18, layer-1-sf-g19, layer-1-sf-g20, layer-1-sf-g21, layer-1-sf-g22, layer-1-sf-g23, layer-1-sf-g24}
          cell-1-axis-y-3
          cell-1-axis-x-3
          cell-1-axis-y2-3
          cell-1-axis-x2-3
          cell-1-axis-title-y
          cell-1-axis-title-x
          cell-1-axis-title-x2
          cell-1-legend
          inset-1
            cell-1-inset-1-plot
              cell-1-inset-1-plot-background
              cell-1-inset-1-panel-area
                cell-1-inset-1-panel-1-1 {layer-1-bar-g25}
                cell-1-inset-1-axis-y-2
                cell-1-inset-1-axis-x-3
                cell-1-inset-1-axis-title-y
                cell-1-inset-1-axis-title-x
      cell-2-plot
        cell-2-plot-background
        cell-2-panel-area
          cell-2-panel-1-1 {layer-1-sf-g26, layer-1-sf-g27, layer-1-sf-g28, layer-1-sf-g29, layer-1-sf-g30, layer-1-sf-g31, layer-1-sf-g32, layer-1-sf-g33, layer-1-sf-g34, layer-1-sf-g35, layer-1-sf-g36, layer-1-sf-g37, layer-1-sf-g38, layer-1-sf-g39, layer-1-sf-g40, layer-1-sf-g41, layer-1-sf-g42, layer-1-sf-g43, layer-1-sf-g44, layer-1-sf-g45, layer-1-sf-g46, layer-1-sf-g47, layer-1-sf-g48, layer-1-sf-g49}
          cell-2-axis-y-3
          cell-2-axis-x-3
          cell-2-axis-y2-3
          cell-2-axis-x2-3
          cell-2-axis-title-y
          cell-2-axis-title-x
          cell-2-axis-title-x2
          cell-2-legend
      cell-3-plot
        cell-3-plot-background
        cell-3-panel-area
          cell-3-panel-1-1 {layer-1-sf-g50, layer-1-sf-g51, layer-1-sf-g52, layer-1-sf-g53, layer-1-sf-g54, layer-1-sf-g55, layer-1-sf-g56, layer-1-sf-g57, layer-1-sf-g58, layer-1-sf-g59, layer-1-sf-g60, layer-1-sf-g61, layer-1-sf-g62, layer-1-sf-g63, layer-1-sf-g64, layer-1-sf-g65, layer-1-sf-g66, layer-1-sf-g67, layer-1-sf-g68, layer-1-sf-g69, layer-1-sf-g70, layer-1-sf-g71, layer-1-sf-g72, layer-1-sf-g73}
          cell-3-axis-y-3
          cell-3-axis-x-3
          cell-3-axis-y2-3
          cell-3-axis-x2-3
          cell-3-axis-title-y
          cell-3-axis-title-x
          cell-3-axis-title-x2
          cell-3-legend
      cell-4-plot
        cell-4-plot-background
        cell-4-panel-area
          cell-4-panel-1-1 {layer-1-sf-g74, layer-1-sf-g75, layer-1-sf-g76, layer-1-sf-g77, layer-1-sf-g78, layer-1-sf-g79, layer-1-sf-g80, layer-1-sf-g81, layer-1-sf-g82, layer-1-sf-g83, layer-1-sf-g84, layer-1-sf-g85, layer-1-sf-g86, layer-1-sf-g87, layer-1-sf-g88, layer-1-sf-g89, layer-1-sf-g90, layer-1-sf-g91, layer-1-sf-g92, layer-1-sf-g93, layer-1-sf-g94, layer-1-sf-g95, layer-1-sf-g96, layer-1-sf-g97}
          cell-4-axis-y-3
          cell-4-axis-x-3
          cell-4-axis-y2-3
          cell-4-axis-x2-3
          cell-4-axis-title-y
          cell-4-axis-title-x
          cell-4-axis-title-x2
          cell-4-legend
      key cell-1:p1-1:l1 (24)
      key cell-2:p1-1:l1 (24)
      key cell-3:p1-1:l1 (24)
      key cell-4:p1-1:l1 (24)
      key legend:color (12)
      lint scales: none

# case 28: container=nested facet=none legend=bottom sec=none coord=flip marginal=none inset=plot xlab=short page=normal titles=tags interact=selection anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=nested facet=none legend=bottom sec=none coord=flip marginal=none inset=plot xlab=short page=normal titles=tags interact=selection anim=none
      known wrong: VP-238: the inset (title and x title) is not laid out on its box
      known wrong: VP-246: the inset wrapper viewport 'inset-1' is not scoped by cell
      known wrong: VP-254: a composition carries no lint scales
      cell-1-plot
        cell-1-plot-background
        cell-1-panel-area
          cell-1-panel-1-1 {layer-1-point-g1, layer-1-point-g2, layer-1-point-g3}
          cell-1-axis-y-1
          cell-1-axis-x-3
          cell-1-axis-title-y
          cell-1-axis-title-x
          cell-1-legend
          inset-1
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
          cell-2-legend
      cell-3-panel-1-1 {layer-1-point-g8, layer-1-point-g9, layer-1-point-g10}
      cell-3-axis-y-4
      cell-3-axis-x-3
      cell-3-axis-title-y
      cell-3-axis-title-x
      cell-3-legend
      cell-4-panel-1-1 {layer-1-point-g11, layer-1-point-g12, layer-1-point-g13}
      cell-4-axis-y-13
      cell-4-axis-x-3
      cell-4-axis-title-y
      cell-4-axis-title-x
      cell-4-legend
      key cell-1:p1-1:l1 (32)
      key cell-2:p1-1:l1 (32)
      key cell-3:p1-1:l1 (32)
      key cell-4:p1-1:l1 (32)
      key legend:color (12)
      lint scales: none

# case 29: container=nested facet=none legend=inside sec=none coord=polar marginal=none inset=plot xlab=short page=narrow titles=titles interact=selection anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=nested facet=none legend=inside sec=none coord=polar marginal=none inset=plot xlab=short page=narrow titles=titles interact=selection anim=none
      known wrong: VP-238: the inset (title and x title) is not laid out on its box
      known wrong: VP-239: a too-narrow page is not handled
      known wrong: VP-246: the inset wrapper viewport 'inset-1' is not scoped by cell
      known wrong: VP-254: a composition carries no lint scales
      cell-1-plot
        cell-1-plot-background
        cell-1-panel-area
          cell-1-panel-1-1 {layer-1-point-g1, layer-1-point-g2, layer-1-point-g3}
          cell-1-legend-inside-anchor
            cell-1-legend
          inset-1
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
          cell-2-legend-inside-anchor
            cell-2-legend
      cell-3-plot
        cell-3-plot-background
        cell-3-panel-area
          cell-3-panel-1-1 {layer-1-point-g8, layer-1-point-g9, layer-1-point-g10}
          cell-3-legend-inside-anchor
            cell-3-legend
      cell-4-plot
        cell-4-plot-background
        cell-4-panel-area
          cell-4-panel-1-1 {layer-1-point-g11, layer-1-point-g12, layer-1-point-g13}
          cell-4-legend-inside-anchor
            cell-4-legend
      key cell-1:p1-1:l1 (32)
      key cell-2:p1-1:l1 (32)
      key cell-3:p1-1:l1 (32)
      key cell-4:p1-1:l1 (32)
      key legend:color (12)
      lint scales: none

# case 30: container=as_mark facet=none legend=inside sec=y coord=cartesian marginal=none inset=none xlab=short page=normal titles=tags interact=selection anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=as_mark facet=none legend=inside sec=y coord=cartesian marginal=none inset=none xlab=short page=normal titles=tags interact=selection anim=none
      known wrong: NEW-1: a plot drawn as a mark has unscoped viewport names and keys
      plot
        plot-background
        panel-area
          panel-1-1 {layer-1-point-g1}
          panel-1-1-overlay
            plot
              plot-background
              panel-area
                panel-1-1 {layer-1-point-g2, layer-1-point-g3, layer-1-point-g4}
                axis-y-2
                axis-x-3
                axis-y2-2
                axis-title-y
                axis-title-x
                legend-inside-anchor
                  legend
          axis-y-1
          axis-x-3
          axis-title-y
          axis-title-x
      key legend:color (3)
      key p1-1:l1 (32)
      lint scales: none

# case 31: container=single facet=none legend=none sec=both coord=cartesian marginal=none inset=none xlab=short page=normal titles=none interact=selection anim=states

    Code
      cat(lines, sep = "\n")
    Output
      container=single facet=none legend=none sec=both coord=cartesian marginal=none inset=none xlab=short page=normal titles=none interact=selection anim=states
      -- frame 1
      plot
        plot-background
        panel-area
          panel-1-1 {layer-1-point-g1, layer-1-point-g2, layer-1-point-g3}
          axis-y-3
          axis-x-3
          axis-y2-3
          axis-x2-3
          axis-title-y
          axis-title-x
          axis-title-x2
      key <bare> (24)
      -- frame 3
      plot
        plot-background
        panel-area
          panel-1-1 {layer-1-point-g1, layer-1-point-g2, layer-1-point-g3}
          axis-y-3
          axis-x-3
          axis-y2-3
          axis-x2-3
          axis-title-y
          axis-title-x
          axis-title-x2
      key <bare> (16)
      lint scales: color(3)

# case 32: container=single facet=wrap legend=right sec=none coord=flip marginal=none inset=none xlab=short page=normal titles=none interact=tooltip anim=states

    Code
      cat(lines, sep = "\n")
    Output
      container=single facet=wrap legend=right sec=none coord=flip marginal=none inset=none xlab=short page=normal titles=none interact=tooltip anim=states
      -- frame 1
      plot
        plot-background
        panel-area
          panel-1-1 {layer-1-point-g1, layer-1-point-g2, layer-1-point-g3}
          panel-1-2 {layer-1-point-g1, layer-1-point-g2}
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
          legend
      key <bare> (27)
      key legend:color (3)
      -- frame 3
      plot
        plot-background
        panel-area
          panel-1-1 {layer-1-point-g1, layer-1-point-g2, layer-1-point-g3}
          panel-1-2
          panel-2-1 {layer-1-point-g1, layer-1-point-g2, layer-1-point-g3}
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
      key <bare> (20)
      key legend:color (3)
      lint scales: color(3)

# case 33: container=single facet=grid legend=none sec=none coord=polar marginal=none inset=none xlab=short page=normal titles=none interact=tooltip anim=states

    Code
      cat(lines, sep = "\n")
    Output
      container=single facet=grid legend=none sec=none coord=polar marginal=none inset=none xlab=short page=normal titles=none interact=tooltip anim=states
      -- frame 1
      plot
        plot-background
        panel-area
          panel-1-1 {layer-1-point-g1, layer-1-point-g2, layer-1-point-g3}
          panel-1-2 {layer-1-point-g1, layer-1-point-g2}
          panel-1-3
          panel-2-1
          panel-2-2 {layer-1-point-g3, layer-1-point-g4}
          panel-2-3
          strip-col-1
          strip-col-2
          strip-col-3
          strip-row-1
          strip-row-2
      key <bare> (27)
      -- frame 3
      plot
        plot-background
        panel-area
          panel-1-1 {layer-1-point-g1, layer-1-point-g2, layer-1-point-g3}
          panel-1-2
          panel-1-3
          panel-2-1
          panel-2-2
          panel-2-3 {layer-1-point-g1, layer-1-point-g2, layer-1-point-g3}
          strip-col-1
          strip-col-2
          strip-col-3
          strip-row-1
          strip-row-2
      key <bare> (20)
      lint scales: color(3)

# case 34: container=hconcat facet=none legend=collect sec=none coord=polar marginal=none inset=none xlab=short page=normal titles=none interact=keys anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=hconcat facet=none legend=collect sec=none coord=polar marginal=none inset=none xlab=short page=normal titles=none interact=keys anim=none
      known wrong: VP-254: a composition carries no lint scales
      legend
      cell-1-plot
        cell-1-plot-background
        cell-1-panel-area
          cell-1-panel-1-1 {layer-1-point-g1, layer-1-point-g2, layer-1-point-g3}
      cell-2-plot
        cell-2-plot-background
        cell-2-panel-area
          cell-2-panel-1-1 {layer-1-point-g4, layer-1-point-g5, layer-1-point-g6}
      key cell-1 (32)
      key cell-2 (32)
      key legend:color (3)
      lint scales: none

# case 35: container=vconcat facet=none legend=collect sec=none coord=flip marginal=none inset=none xlab=short page=normal titles=none interact=tooltip anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=vconcat facet=none legend=collect sec=none coord=flip marginal=none inset=none xlab=short page=normal titles=none interact=tooltip anim=none
      known wrong: VP-254: a composition carries no lint scales
      legend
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
      key cell-1:p1-1:l1 (32)
      key cell-2:p1-1:l1 (32)
      key legend:color (3)
      lint scales: none

# case 36: container=indep facet=none legend=none sec=none coord=flip marginal=none inset=none xlab=short page=normal titles=none interact=none anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=indep facet=none legend=none sec=none coord=flip marginal=none inset=none xlab=short page=normal titles=none interact=none anim=none
      known wrong: VP-254: a composition carries no lint scales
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
      lint scales: none

# case 37: container=as_mark facet=none legend=none sec=none coord=polar marginal=none inset=none xlab=short page=normal titles=none interact=none anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=as_mark facet=none legend=none sec=none coord=polar marginal=none inset=none xlab=short page=normal titles=none interact=none anim=none
      known wrong: NEW-1: a plot drawn as a mark has unscoped viewport names and keys
      plot
        plot-background
        panel-area
          panel-1-1 {layer-1-point-g1}
          panel-1-1-overlay
            plot
              plot-background
              panel-area
                panel-1-1 {layer-1-point-g2, layer-1-point-g3, layer-1-point-g4}
          axis-y-1
          axis-x-3
          axis-title-y
          axis-title-x
      lint scales: none

# case 38: container=single facet=none legend=none sec=none coord=cartesian marginal=density inset=none xlab=short page=normal titles=none interact=none anim=states

    Code
      cat(lines, sep = "\n")
    Output
      container=single facet=none legend=none sec=none coord=cartesian marginal=density inset=none xlab=short page=normal titles=none interact=none anim=states
      -- frame 1
      plot
        plot-background
        panel-area
          panel-1-1 {layer-1-point-g1, layer-1-point-g2, layer-1-point-g3}
          marginal-top
          marginal-right
          axis-y-3
          axis-x-3
          axis-title-y
          axis-title-x
      key <bare> (27)
      -- frame 3
      plot
        plot-background
        panel-area
          panel-1-1 {layer-1-point-g1, layer-1-point-g2, layer-1-point-g3}
          marginal-top
          marginal-right
          axis-y-3
          axis-x-3
          axis-title-y
          axis-title-x
      key <bare> (20)
      lint scales: color(3)

# case 39: container=hconcat facet=none legend=right sec=none coord=cartesian marginal=density inset=panel xlab=long page=short titles=titles interact=tooltip anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=hconcat facet=none legend=right sec=none coord=cartesian marginal=density inset=panel xlab=long page=short titles=titles interact=tooltip anim=none
      known wrong: VP-237: thinned x labels collide with neighbouring panels or cells
      known wrong: VP-238: the inset (title and x title) is not laid out on its box
      known wrong: VP-240: the independent layout drops cell rows before the figure title
      known wrong: VP-246: the inset wrapper viewport 'inset-1' is not scoped by cell
      known wrong: VP-254: a composition carries no lint scales
      warning: Not enough height for the panels: left out the cell x-axis titles and cell x tick labels.
      ! The panels still have almost no room.
      i Make the plot (or its composition cell) taller to keep them.
      cell-1-plot
        cell-1-plot-background
        cell-1-panel-area
          cell-1-panel-1-1 {layer-1-point-g1, layer-1-point-g2, layer-1-point-g3}
          cell-1-marginal-top
          cell-1-marginal-right
          cell-1-axis-y-3
          cell-1-axis-title-y
          cell-1-legend
          inset-1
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
          cell-2-axis-y-2
          cell-2-axis-title-y
          cell-2-legend
      key cell-1:p1-1:l1 (34)
      key cell-2:p1-1:l1 (32)
      key legend:color (6)
      lint scales: none

# case 40: container=vconcat facet=none legend=bottom sec=none coord=cartesian marginal=density inset=plot xlab=short page=narrow titles=tags interact=keys anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=vconcat facet=none legend=bottom sec=none coord=cartesian marginal=density inset=plot xlab=short page=narrow titles=tags interact=keys anim=none
      known wrong: VP-238: the inset (title and x title) is not laid out on its box
      known wrong: VP-239: a too-narrow page is not handled
      known wrong: VP-246: the inset wrapper viewport 'inset-1' is not scoped by cell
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
          cell-1-legend
          inset-1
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
          cell-2-legend
      key cell-1 (34)
      key cell-2 (32)
      key legend:color (6)
      lint scales: none

# case 41: container=indep facet=none legend=inside sec=none coord=cartesian marginal=density inset=none xlab=short page=normal titles=none interact=selection anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=indep facet=none legend=inside sec=none coord=cartesian marginal=density inset=none xlab=short page=normal titles=none interact=selection anim=none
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
      cell-2-plot
        cell-2-plot-background
        cell-2-panel-area
          cell-2-panel-1-1 {layer-1-point-g4, layer-1-point-g5, layer-1-point-g6}
          cell-2-axis-y-1
          cell-2-axis-x-3
          cell-2-axis-title-y
          cell-2-axis-title-x
          cell-2-legend-inside-anchor
            cell-2-legend
      key cell-1:p1-1:l1 (34)
      key cell-2:p1-1:l1 (32)
      key legend:color (6)
      lint scales: none

# case 42: container=nested facet=none legend=nested_collect sec=none coord=cartesian marginal=density inset=panel xlab=short page=short titles=titles interact=none anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=nested facet=none legend=nested_collect sec=none coord=cartesian marginal=density inset=panel xlab=short page=short titles=titles interact=none anim=none
      known wrong: VP-238: the inset (title and x title) is not laid out on its box
      known wrong: VP-240: the independent layout drops cell rows before the figure title
      known wrong: VP-244: each nested composition names its collected legend 'legend'
      known wrong: VP-246: the inset wrapper viewport 'inset-1' is not scoped by cell
      known wrong: VP-254: a composition carries no lint scales
      warning: Not enough height for the panels: left out the cell x-axis titles and cell x tick labels.
      ! The panels still have almost no room.
      i Make the plot (or its composition cell) taller to keep them.
      legend
      cell-1-plot
        cell-1-plot-background
        cell-1-panel-area
          cell-1-panel-1-1 {layer-1-point-g1, layer-1-point-g2, layer-1-point-g3}
          cell-1-marginal-top
          cell-1-marginal-right
          cell-1-axis-y-3
          cell-1-axis-title-y
          inset-1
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
          cell-2-axis-title-y
      legend
      cell-3-panel-1-1 {layer-1-point-g8, layer-1-point-g9, layer-1-point-g10}
      cell-3-axis-y-4
      cell-3-axis-title-y
      cell-4-panel-1-1 {layer-1-point-g11, layer-1-point-g12, layer-1-point-g13}
      cell-4-axis-y-12
      cell-4-axis-title-y
      lint scales: none

# case 43: container=as_mark facet=none legend=none sec=none coord=cartesian marginal=density inset=none xlab=short page=normal titles=none interact=none anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=as_mark facet=none legend=none sec=none coord=cartesian marginal=density inset=none xlab=short page=normal titles=none interact=none anim=none
      known wrong: NEW-1: a plot drawn as a mark has unscoped viewport names and keys
      plot
        plot-background
        panel-area
          panel-1-1 {layer-1-point-g1}
          panel-1-1-overlay
            plot
              plot-background
              panel-area
                panel-1-1 {layer-1-point-g2, layer-1-point-g3, layer-1-point-g4}
                marginal-top
                marginal-right
                axis-y-3
                axis-x-3
                axis-title-y
                axis-title-x
          axis-y-1
          axis-x-3
          axis-title-y
          axis-title-x
      lint scales: none

# case 44: container=vtable facet=none legend=right sec=none coord=cartesian marginal=none inset=none xlab=short page=short titles=none interact=none anim=none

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
      lint scales: none

# case 45: container=vtable facet=none legend=right sec=none coord=cartesian marginal=none inset=none xlab=short page=narrow titles=none interact=none anim=none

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
      lint scales: none

# case 46: container=nested facet=grid legend=nested_collect sec=y coord=fixed marginal=none inset=plot xlab=short page=narrow titles=tags interact=keys anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=nested facet=grid legend=nested_collect sec=y coord=fixed marginal=none inset=plot xlab=short page=narrow titles=tags interact=keys anim=none
      known wrong: VP-238: the inset (title and x title) is not laid out on its box
      known wrong: VP-239: a too-narrow page is not handled
      known wrong: VP-244: each nested composition names its collected legend 'legend'
      known wrong: VP-246: the inset wrapper viewport 'inset-1' is not scoped by cell
      known wrong: VP-254: a composition carries no lint scales
      legend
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
          inset-1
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
          cell-2-axis-x-3
          cell-2-axis-y2-1
          cell-2-axis-title-y
          cell-2-axis-title-x
      legend
      cell-3-plot
        cell-3-plot-background
        cell-3-panel-area
          cell-3-panel-1-1 {layer-1-point-g15, layer-1-point-g16, layer-1-point-g17}
          cell-3-axis-y-1
          cell-3-axis-x-3
          cell-3-axis-y2-1
          cell-3-axis-title-y
          cell-3-axis-title-x
      cell-4-plot
        cell-4-plot-background
        cell-4-panel-area
          cell-4-panel-1-1 {layer-1-point-g18, layer-1-point-g19, layer-1-point-g20}
          cell-4-axis-y-1
          cell-4-axis-x-3
          cell-4-axis-y2-1
          cell-4-axis-title-y
          cell-4-axis-title-x
      key cell-1 (32)
      key cell-2 (32)
      key cell-3 (32)
      key cell-4 (32)
      key legend:color (6)
      lint scales: none

# case 47: container=nested facet=none legend=nested_collect sec=both coord=sf marginal=none inset=none xlab=short page=normal titles=none interact=tooltip anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=nested facet=none legend=nested_collect sec=both coord=sf marginal=none inset=none xlab=short page=normal titles=none interact=tooltip anim=none
      known wrong: VP-244: each nested composition names its collected legend 'legend'
      known wrong: VP-254: a composition carries no lint scales
      legend
      cell-1-plot
        cell-1-plot-background
        cell-1-panel-area
          cell-1-panel-1-1 {layer-1-sf-g1, layer-1-sf-g2, layer-1-sf-g3, layer-1-sf-g4, layer-1-sf-g5, layer-1-sf-g6, layer-1-sf-g7, layer-1-sf-g8, layer-1-sf-g9, layer-1-sf-g10, layer-1-sf-g11, layer-1-sf-g12, layer-1-sf-g13, layer-1-sf-g14, layer-1-sf-g15, layer-1-sf-g16, layer-1-sf-g17, layer-1-sf-g18, layer-1-sf-g19, layer-1-sf-g20, layer-1-sf-g21, layer-1-sf-g22, layer-1-sf-g23, layer-1-sf-g24}
          cell-1-axis-y-3
          cell-1-axis-x-3
          cell-1-axis-y2-3
          cell-1-axis-x2-3
          cell-1-axis-title-y
          cell-1-axis-title-x
          cell-1-axis-title-x2
      cell-2-plot
        cell-2-plot-background
        cell-2-panel-area
          cell-2-panel-1-1 {layer-1-sf-g25, layer-1-sf-g26, layer-1-sf-g27, layer-1-sf-g28, layer-1-sf-g29, layer-1-sf-g30, layer-1-sf-g31, layer-1-sf-g32, layer-1-sf-g33, layer-1-sf-g34, layer-1-sf-g35, layer-1-sf-g36, layer-1-sf-g37, layer-1-sf-g38, layer-1-sf-g39, layer-1-sf-g40, layer-1-sf-g41, layer-1-sf-g42, layer-1-sf-g43, layer-1-sf-g44, layer-1-sf-g45, layer-1-sf-g46, layer-1-sf-g47, layer-1-sf-g48}
          cell-2-axis-y-3
          cell-2-axis-x-3
          cell-2-axis-y2-3
          cell-2-axis-x2-3
          cell-2-axis-title-y
          cell-2-axis-title-x
          cell-2-axis-title-x2
      legend
      cell-3-plot
        cell-3-plot-background
        cell-3-panel-area
          cell-3-panel-1-1 {layer-1-sf-g49, layer-1-sf-g50, layer-1-sf-g51, layer-1-sf-g52, layer-1-sf-g53, layer-1-sf-g54, layer-1-sf-g55, layer-1-sf-g56, layer-1-sf-g57, layer-1-sf-g58, layer-1-sf-g59, layer-1-sf-g60, layer-1-sf-g61, layer-1-sf-g62, layer-1-sf-g63, layer-1-sf-g64, layer-1-sf-g65, layer-1-sf-g66, layer-1-sf-g67, layer-1-sf-g68, layer-1-sf-g69, layer-1-sf-g70, layer-1-sf-g71, layer-1-sf-g72}
          cell-3-axis-y-3
          cell-3-axis-x-3
          cell-3-axis-y2-3
          cell-3-axis-x2-3
          cell-3-axis-title-y
          cell-3-axis-title-x
          cell-3-axis-title-x2
      cell-4-plot
        cell-4-plot-background
        cell-4-panel-area
          cell-4-panel-1-1 {layer-1-sf-g73, layer-1-sf-g74, layer-1-sf-g75, layer-1-sf-g76, layer-1-sf-g77, layer-1-sf-g78, layer-1-sf-g79, layer-1-sf-g80, layer-1-sf-g81, layer-1-sf-g82, layer-1-sf-g83, layer-1-sf-g84, layer-1-sf-g85, layer-1-sf-g86, layer-1-sf-g87, layer-1-sf-g88, layer-1-sf-g89, layer-1-sf-g90, layer-1-sf-g91, layer-1-sf-g92, layer-1-sf-g93, layer-1-sf-g94, layer-1-sf-g95, layer-1-sf-g96}
          cell-4-axis-y-3
          cell-4-axis-x-3
          cell-4-axis-y2-3
          cell-4-axis-x2-3
          cell-4-axis-title-y
          cell-4-axis-title-x
          cell-4-axis-title-x2
      key cell-1:p1-1:l1 (24)
      key cell-2:p1-1:l1 (24)
      key cell-3:p1-1:l1 (24)
      key cell-4:p1-1:l1 (24)
      key legend:color (6)
      lint scales: none

# case 48: container=nested facet=none legend=nested_collect sec=none coord=flip marginal=none inset=none xlab=short page=normal titles=none interact=none anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=nested facet=none legend=nested_collect sec=none coord=flip marginal=none inset=none xlab=short page=normal titles=none interact=none anim=none
      known wrong: VP-244: each nested composition names its collected legend 'legend'
      known wrong: VP-254: a composition carries no lint scales
      legend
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
      legend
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
      lint scales: none

# case 49: container=nested facet=none legend=nested_collect sec=none coord=polar marginal=none inset=none xlab=short page=normal titles=none interact=none anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=nested facet=none legend=nested_collect sec=none coord=polar marginal=none inset=none xlab=short page=normal titles=none interact=none anim=none
      known wrong: VP-244: each nested composition names its collected legend 'legend'
      known wrong: VP-254: a composition carries no lint scales
      legend
      cell-1-plot
        cell-1-plot-background
        cell-1-panel-area
          cell-1-panel-1-1 {layer-1-point-g1, layer-1-point-g2, layer-1-point-g3}
      cell-2-plot
        cell-2-plot-background
        cell-2-panel-area
          cell-2-panel-1-1 {layer-1-point-g4, layer-1-point-g5, layer-1-point-g6}
      legend
      cell-3-plot
        cell-3-plot-background
        cell-3-panel-area
          cell-3-panel-1-1 {layer-1-point-g7, layer-1-point-g8, layer-1-point-g9}
      cell-4-plot
        cell-4-plot-background
        cell-4-panel-area
          cell-4-panel-1-1 {layer-1-point-g10, layer-1-point-g11, layer-1-point-g12}
      lint scales: none

# case 50: container=hconcat facet=none legend=collect sec=none coord=cartesian marginal=density inset=none xlab=short page=normal titles=none interact=none anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=hconcat facet=none legend=collect sec=none coord=cartesian marginal=density inset=none xlab=short page=normal titles=none interact=none anim=none
      known wrong: VP-245: marginals vanish in aligned cells
      known wrong: VP-254: a composition carries no lint scales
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
      lint scales: none

# case 51: container=single facet=none legend=bottom sec=x coord=fixed marginal=none inset=none xlab=long page=short titles=titles interact=keys anim=states

    Code
      cat(lines, sep = "\n")
    Output
      container=single facet=none legend=bottom sec=x coord=fixed marginal=none inset=none xlab=long page=short titles=titles interact=keys anim=states
      known wrong: VP-239: a bottom legend is never dropped on a short page
      known wrong: VP-249: secondary x labels never thin
      warning: Not enough height for the panels: left out the caption, subtitle, title, secondary x axis, x-axis title, and x tick labels.
      i Make the plot (or its composition cell) taller to keep them.
      -- frame 1
      plot
        plot-background
        panel-area
          panel-1-1 {layer-1-point-g1, layer-1-point-g2, layer-1-point-g3}
          axis-y-1
          axis-title-y
          legend
      key <bare> (27)
      key legend:color (3)
      -- frame 3
      plot
        plot-background
        panel-area
          panel-1-1 {layer-1-point-g1, layer-1-point-g2, layer-1-point-g3}
          axis-y-1
          axis-title-y
          legend
      key <bare> (20)
      key legend:color (3)
      lint scales: color(3)

# case 52: container=single facet=none legend=inside sec=y coord=sf marginal=none inset=none xlab=short page=narrow titles=tags interact=none anim=states

    Code
      cat(lines, sep = "\n")
    Output
      container=single facet=none legend=inside sec=y coord=sf marginal=none inset=none xlab=short page=narrow titles=tags interact=none anim=states
      known wrong: VP-239: a too-narrow page is not handled
      -- frame 1
      plot
        plot-background
        panel-area
          panel-1-1 {layer-1-sf-g1, layer-1-sf-g2, layer-1-sf-g3, layer-1-sf-g4, layer-1-sf-g5, layer-1-sf-g6, layer-1-sf-g7, layer-1-sf-g8}
          axis-y-2
          axis-x-3
          axis-y2-2
          axis-title-y
          axis-title-x
          legend-inside-anchor
            legend
      key <bare> (16)
      -- frame 3
      plot
        plot-background
        panel-area
          panel-1-1 {layer-1-sf-g1, layer-1-sf-g2, layer-1-sf-g3, layer-1-sf-g4, layer-1-sf-g5, layer-1-sf-g6, layer-1-sf-g7, layer-1-sf-g8}
          axis-y-2
          axis-x-3
          axis-y2-2
          axis-title-y
          axis-title-x
          legend-inside-anchor
            legend
      key <bare> (16)
      lint scales: fill(3)

# case 53: container=single facet=none legend=none sec=none coord=sf marginal=none inset=none xlab=short page=normal titles=none interact=none anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=single facet=none legend=none sec=none coord=sf marginal=none inset=none xlab=short page=normal titles=none interact=none anim=none
      plot
        plot-background
        panel-area
          panel-1-1 {layer-1-sf-g1, layer-1-sf-g2, layer-1-sf-g3}
          axis-y-1
          axis-x-3
          axis-title-y
          axis-title-x
      lint scales: fill(3)

# case 54: container=vtable_in_comp facet=none legend=right sec=none coord=cartesian marginal=none inset=none xlab=short page=normal titles=none interact=none anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=vtable_in_comp facet=none legend=right sec=none coord=cartesian marginal=none inset=none xlab=short page=normal titles=none interact=none anim=none
      EXPECTED ERROR: Composition expects <PlotSpec> or <PlotComposition> objects.
      x Argument 2 is a <vellumplot::VTable> object.

# case 55: container=hconcat facet=none legend=right sec=none coord=cartesian marginal=none inset=none xlab=short page=normal titles=none interact=none anim=states

    Code
      cat(lines, sep = "\n")
    Output
      container=hconcat facet=none legend=right sec=none coord=cartesian marginal=none inset=none xlab=short page=normal titles=none interact=none anim=states
      EXPECTED ERROR: `plot` must be a <PlotSpec> from `vplot()`.

# case 56: container=single facet=none legend=right sec=none coord=cartesian marginal=none inset=panel xlab=short page=normal titles=none interact=none anim=states

    Code
      cat(lines, sep = "\n")
    Output
      container=single facet=none legend=right sec=none coord=cartesian marginal=none inset=panel xlab=short page=normal titles=none interact=none anim=states
      EXPECTED ERROR: `plot` must be a <PlotSpec> from `vplot()`.

# case 57: container=as_mark facet=none legend=right sec=none coord=cartesian marginal=none inset=panel xlab=short page=normal titles=none interact=none anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=as_mark facet=none legend=right sec=none coord=cartesian marginal=none inset=panel xlab=short page=normal titles=none interact=none anim=none
      EXPECTED ERROR: `grob` must be a grob, a gtree or a list of grobs, not a <vellumplot::PlotComposition> object.

# case 58: container=single facet=none legend=right sec=x coord=flip marginal=none inset=none xlab=short page=normal titles=none interact=none anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=single facet=none legend=right sec=x coord=flip marginal=none inset=none xlab=short page=normal titles=none interact=none anim=none
      EXPECTED ERROR: A secondary axis is only supported with the default Cartesian coordinate system.
      i Remove `coord_flip()` / `coord_polar()` / `coord_trans()`, or drop the `sec.axis`.

# case 59: container=single facet=none legend=right sec=y coord=polar marginal=none inset=none xlab=short page=normal titles=none interact=none anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=single facet=none legend=right sec=y coord=polar marginal=none inset=none xlab=short page=normal titles=none interact=none anim=none
      EXPECTED ERROR: A secondary axis is only supported with the default Cartesian coordinate system.
      i Remove `coord_flip()` / `coord_polar()` / `coord_trans()`, or drop the `sec.axis`.

# case 60: container=single facet=wrap legend=right sec=none coord=cartesian marginal=density inset=none xlab=short page=normal titles=none interact=none anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=single facet=wrap legend=right sec=none coord=cartesian marginal=density inset=none xlab=short page=normal titles=none interact=none anim=none
      EXPECTED ERROR: `add_marginal()` is not supported with facets (single panel only).

# case 61: container=single facet=none legend=right sec=none coord=polar marginal=density inset=none xlab=short page=normal titles=none interact=none anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=single facet=none legend=right sec=none coord=polar marginal=density inset=none xlab=short page=normal titles=none interact=none anim=none
      EXPECTED ERROR: `add_marginal()` requires the default Cartesian coordinate system (no flip/polar/fixed/sf).

# case 62: container=single facet=none legend=right sec=x coord=cartesian marginal=density inset=none xlab=short page=normal titles=none interact=none anim=none

    Code
      cat(lines, sep = "\n")
    Output
      container=single facet=none legend=right sec=x coord=cartesian marginal=density inset=none xlab=short page=normal titles=none interact=none anim=none
      EXPECTED ERROR: A secondary axis is not supported together with `add_marginal()`.

