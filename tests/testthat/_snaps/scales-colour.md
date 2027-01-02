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
      "19c7eb0c8a3850d4b5e8b1c8a9b633c1" "ea97fbc3abc716a1c707aaab26198137" 
                      point_colour_shape                  point_colour_cont 
      "a8bca2deec0ee1ca1976aa21455bbacd" "d06ad9cc0662d1712670c83121bdb3b8" 
                          tile_fill_cont                       tile_viridis 
      "f8ffb1f7c99844a6f9f814f7c333dd70" "777e5afa071620146474bbac80d5f2ce" 
                             tile_binned                           box_fill 
      "0614afcaa763c6dcd7df0a99f1358cf3" "d05cfd4d2843727d1b9bfe49cc6da6e3" 
                              box_colour                         bar_brewer 
      "7da7c86c2a3a764f981a414d317c5375" "5a26fb85e72831b4e59c40ec806d99e7" 
                            density_fill                          labs_fill 
      "36b27dddcce1fb4e2dbbabbeeacdb69b" "1ac7a68a2fb3ca0a4006c0213c161ef2" 
                             labs_colour                         facet_fill 
      "b14868b06bb41e98e1cb9e68910578d4" "5703a6b54e41bf9c67be99c3d103e5b5" 
                          marginal_group                   interactive_fill 
      "92113f16324689f764d3d2a506ccfd53" "42d6df30e10b1d182a33585fc961d6ce" 
                   interactive_cont_fill 
      "c36451f505191ce700aad8d26ca20ca0" 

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

