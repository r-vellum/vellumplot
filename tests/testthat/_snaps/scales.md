# one channel mapped to mixed variable types is a clear error

    Code
      train(p)
    Condition
      Error in `.colour_channel_type()`:
      ! Layers map color to incompatible variable types.
      x One layer maps it to a quantitative variable, another to a nominal one.
      i Layers share one color scale, so every layer mapping it must use the same kind of variable.
      i Convert one of them (e.g. with `factor()` or `as.numeric()`), or set the scale type explicitly.

# single-channel colour / fill plots are unchanged by split scales

    Code
      sigs
    Output
                                bar_fill                   bar_fill_outline 
      "7b5e7ae65c6625dac57bac0fb4f97db8" "7a328c9743d26fe379ec5fe036b1f066" 
                      point_colour_shape                  point_colour_cont 
      "e5efd29cc3d1a93b3bcb7dd5d5062007" "b46c0f86c237d6653403309a3663f9da" 
                          tile_fill_cont                       tile_viridis 
      "199a7623a05780c5b7231fc020cb94f0" "4ada63c52aaf63d3fb855eb94872b7f8" 
                             tile_binned                           box_fill 
      "ee550a9b496f816ea4b6ea19ef15cff6" "7167ffcd9ba245b280bee75f5f1a98bd" 
                              box_colour                         bar_brewer 
      "82f502ec1b255d9d13e50ff4d38027b5" "fd5068d70f069ff6eacc7a506d2dd4c4" 
                            density_fill                          labs_fill 
      "5b5cecdf297fcfbe8ba38ef1115227c0" "7d4cacb3018aba2830c5f2a19fce3d43" 
                             labs_colour                         facet_fill 
      "1572efcfa9eec751d551f38e564df1e0" "c22eb380560fa3cf63a85966ed4a4abb" 
                          marginal_group                   interactive_fill 
      "47f4aabe7e5676549c45f7bfc67e60f6" "16d139262634d267342c02f792aceee1" 
                   interactive_cont_fill 
      "5dc7a479ea15c65c7066befa5001057a" 

# ColorBrewer names match loosely; type/palette index and direction

    Code
      scale_color_brewer(base, type = "qual", palette = 99)
    Condition
      Error in `scale_color_brewer()`:
      ! A numeric `palette` must be a whole number from 1 to 8 for `type = "qual"`.
    Code
      scale_color_brewer(base, palette = "Set1", direction = 2)
    Condition
      Error in `scale_color_brewer()`:
      ! `direction` must be 1 or -1.

