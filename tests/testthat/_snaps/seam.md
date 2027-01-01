# render_plot() and plot_data_uri() take what plot_svg() takes

    Code
      render_plot(list(), f)
    Condition
      Error in `render_plot()`:
      ! `plot` must be a <PlotSpec>, <PlotComposition> or <VTable>, not an empty list.
      i A ggplot, a grid grob or a vellum scene also works.

# render_plot() warns that an HTML file ignores cvd, text and dpi

    Code
      render_plot(p, f, cvd = "protanopia", text = "outline", dpi = 300)
    Condition
      Warning:
      `render_plot()` ignores `cvd`, `text`, and `dpi` for an ".html" file.

# render_plot() declines a still plot as WebP and suggests a PNG

    Code
      render_plot(cars_pts(), "plot.webp")
    Condition
      Error in `render_plot()`:
      ! `render_plot()` cannot write ".webp" files.
      x WebP is not supported: vellum has no WebP encoder.
      i Use ".png" (lossless) or ".jpg" instead.

# scatter with a discrete colour legend and a line overlay

    Code
      scene_digest(p)
    Output
      $n_elements
      [1] 67
      
      $marks
      $marks$rect
      [1] 2
      
      $marks$segment
      [1] 30
      
      $marks$point
      [1] 35
      
      
      $panels
      [1] "axis-x-3"        "axis-y-1"        "legend"          "panel-1-1"      
      [5] "plot-background"
      
      $scales
      $scales[[1]]
      $scales[[1]]$panel
      [1] "panel-1-1"
      
      $scales[[1]]$x
      [1] 1.317 5.620
      
      $scales[[1]]$y
      [1]  9.225 35.075
      
      
      

# bar chart (count stat)

    Code
      scene_digest(p)
    Output
      $n_elements
      [1] 20
      
      $marks
      $marks$rect
      [1] 5
      
      $marks$segment
      [1] 15
      
      
      $panels
      [1] "axis-x-3"        "axis-y-1"        "panel-1-1"       "plot-background"
      
      $scales
      $scales[[1]]
      $scales[[1]]$panel
      [1] "panel-1-1"
      
      $scales[[1]]$x
      [1] 0.5 3.5
      
      $scales[[1]]$y
      [1] -0.7 14.7
      
      
      

# histogram

    Code
      scene_digest(p)
    Output
      $n_elements
      [1] 63
      
      $marks
      $marks$segment
      [1] 31
      
      $marks$rect
      [1] 32
      
      
      $panels
      [1] "axis-x-3"        "axis-y-1"        "panel-1-1"       "plot-background"
      
      $scales
      $scales[[1]]
      $scales[[1]]$panel
      [1] "panel-1-1"
      
      $scales[[1]]$x
      [1]  8.779 35.521
      
      $scales[[1]]$y
      [1] -0.2  4.2
      
      
      

# boxplot grouped by a discrete x

    Code
      scene_digest(p)
    Output
      $n_elements
      [1] 40
      
      $marks
      $marks$point
      [1] 3
      
      $marks$rect
      [1] 5
      
      $marks$segment
      [1] 32
      
      
      $panels
      [1] "axis-x-3"        "axis-y-1"        "panel-1-1"       "plot-background"
      
      $scales
      $scales[[1]]
      $scales[[1]]$panel
      [1] "panel-1-1"
      
      $scales[[1]]$x
      [1] 0.5 3.5
      
      $scales[[1]]$y
      [1]  9.225 35.075
      
      
      

# loess smooth over a scatter

    Code
      scene_digest(p)
    Output
      $n_elements
      [1] 56
      
      $marks
      $marks$rect
      [1] 2
      
      $marks$segment
      [1] 22
      
      $marks$point
      [1] 32
      
      
      $panels
      [1] "axis-x-3"        "axis-y-1"        "panel-1-1"       "plot-background"
      
      $scales
      $scales[[1]]
      $scales[[1]]$panel
      [1] "panel-1-1"
      
      $scales[[1]]$x
      [1] 1.317 5.620
      
      $scales[[1]]$y
      [1]  6.857 37.419
      
      
      

# facet_wrap over a discrete variable

    Code
      scene_digest(p)
    Output
      $n_elements
      [1] 117
      
      $marks
      $marks$rect
      [1] 7
      
      $marks$point
      [1] 32
      
      $marks$segment
      [1] 78
      
      
      $panels
       [1] "axis-x-3"        "axis-x-5"        "axis-x-7"        "axis-y-2"       
       [5] "panel-1-1"       "panel-1-2"       "panel-1-3"       "plot-background"
       [9] "strip-1-1"       "strip-1-2"       "strip-1-3"      
      
      $scales
      $scales[[1]]
      $scales[[1]]$panel
      [1] "panel-1-1"
      
      $scales[[1]]$x
      [1] 1.317 5.620
      
      $scales[[1]]$y
      [1]  9.225 35.075
      
      
      $scales[[2]]
      $scales[[2]]$panel
      [1] "panel-1-2"
      
      $scales[[2]]$x
      [1] 1.317 5.620
      
      $scales[[2]]$y
      [1]  9.225 35.075
      
      
      $scales[[3]]
      $scales[[3]]$panel
      [1] "panel-1-3"
      
      $scales[[3]]$x
      [1] 1.317 5.620
      
      $scales[[3]]$y
      [1]  9.225 35.075
      
      
      

