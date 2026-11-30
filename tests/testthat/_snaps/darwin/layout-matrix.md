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

# ink: an SVG hash per case (macOS only)

    Code
      cat(paste(lm_ids, hashes), sep = "\n")
    Output
      case 01 8498a3f2714758d1742edf72e039f541
      case 02 ec12f62dd5f837532a011d98c1a2cb27
      case 03 f69e814eb7591d678f8bdd5243232aba
      case 04 dcfd7b5720a013567b8b04326c339b5b
      case 05 7dc3901b4800ef8760d2538e7c271bc1
      case 06 e1077a7ec349812e36d62d4e1aeb4045
      case 07 b84e1a07c3ec06ac55191df4a9dfa92a
      case 08 46748bc5a8e65006f14c1073e97bd815
      case 09 2a2a766eebb75fb972440020020233ea
      case 10 1f86a1cc15b7f784d3aedcb65a23f381
      case 11 0003995c9bb4f487de6d5aa0e0aefaa4
      case 12 1d16e333ce426bfa3ed2663fe39d5bdf
      case 13 71899f68b6180d34ffa6b4a0834e3668
      case 14 9eeda2e40bb310cd70d829cd5cd8527a
      case 15 b27b772eae1ba56c286e4efb1848c558
      case 16 235428a711883ba1a1b53d76ed9e0acb
      case 17 d36fa890e3dc6cc4c204b22543a5a588
      case 18 4149c2e50d16a540745c2ffda94aa9ff
      case 19 6b0be153ac211172c08d62a094dbd5e8
      case 20 7e7ef378528bfdcf6b34eacd4a0bb447
      case 21 139d2552f4262967c6c371a1c530946e
      case 22 ee81d005dc6b4638e78938043026505e
      case 23 593473f4a9eb37930b43ab3aea3f70b0
      case 24 790558e55ee5720a643b7a6d31097b6d
      case 25 3e134e81cf72ba8d3fdc2ec186985b24
      case 26 10f4dc8e57f5a03a947f70b128f4da1a
      case 27 8384a8e6225acc9bbf747796f7f09d35
      case 28 2bf205329ffaa7aeae9ca3195fed38f9
      case 29 7c9c8dd818ed5cb75bf5fada9e1e6ad1
      case 30 9fc11bf31434a54cd833e0745b3c5350
      case 31 b91539d12243b2825edf1328175246e0 729dee93ea62dd47ef62b5e2305329ab
      case 32 ac9c9063e9cfabb84f40666eb4f0deac 2b326a294edcc5ef2a70063ff8ff6595
      case 33 5988029378395a06dc91e2d8263e3d98 e2c331de8149c8009353a8aebd73292d
      case 34 5c69ee5136a3ac63d23c1f135f703b2c
      case 35 626d9c5fe2b61f994af2df4e80eec97f
      case 36 6bfb88a2c4bee0705d074ad582601459
      case 37 9adb0d7fb548464ffb069992918beabd
      case 38 9d810e07498d8b7948890cd6887baf58 650a9e30f832bfceff08c704f4d84854
      case 39 dcfd4e69012d5d184351651bfcdc8e44
      case 40 17b5064006ce2cedb05b21bfaf48547e
      case 41 2393123bcdc08b3bce96a5cbca11428c
      case 42 202f0570cf5537d270384b8784a6fd74
      case 43 f6d243fa694ff3a61f347b68e7d4c67d
      case 44 fc1b045779e2da004ca64bf0d1bc3af6
      case 45 f029f46b6a636896e5effc8fae725147
      case 46 80709e6cb4ca154e97f1710d5a4264ba
      case 47 6c05a1878290b1c0288bef23b829c4f9
      case 48 c98d99459f0bf32c840c22c4ec1ff2f6
      case 49 3dfaa6cece7ba0236aa14d82f6d8e263
      case 50 0ac1540e34cad0ae98b347d533dcc884
      case 51 75711420d489e479d6113c7f88e02b1a 32c847c521e0a543b0c6c21996ecc32b
      case 52 73ddc2edcb2657e54dfd25372119ebe4 7f5396f8a0c3a8f45c5a0361a9f8c16a
      case 53 fca01b1dae2ee52fbbdeca435de21cb4
      case 54 error
      case 55 error
      case 56 error
      case 57 error
      case 58 error
      case 59 error
      case 60 error
      case 61 error
      case 62 error

