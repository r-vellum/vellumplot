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
      "ed51fa6da552a30e7c55b7be28bf5ac6" "70f02d6fd62f87e7e5ef29e2e363d15d" 
                      point_colour_shape                  point_colour_cont 
      "0ce909f9622818823dba60e31d5ff0af" "d06ad9cc0662d1712670c83121bdb3b8" 
                          tile_fill_cont                       tile_viridis 
      "f8ffb1f7c99844a6f9f814f7c333dd70" "777e5afa071620146474bbac80d5f2ce" 
                             tile_binned                           box_fill 
      "0614afcaa763c6dcd7df0a99f1358cf3" "870b8c2f72a21a01313b5745de0702f3" 
                              box_colour                         bar_brewer 
      "5f828eb28d49bc2df30dd1e23e1dc03b" "ef52996aa6f1370e6823f7c7fe93c079" 
                            density_fill                          labs_fill 
      "6e57c51c999f6bd58fce568b58d17c74" "8bd70ce85c985e0b77f229c05699d510" 
                             labs_colour                         facet_fill 
      "04178d771e95058e315a73dd9404cc7d" "f2cb65080f950e34858162514d1c244b" 
                          marginal_group                   interactive_fill 
      "c121aa465ea9e99fda2aef6b34f58058" "0db466e03f7c5601acd1fb359ca30c82" 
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

