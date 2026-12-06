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
      "5aa48ee06bc35cc0e0c6eb8a4811d438" "a71fc2bdade63e3296d0f29bdc89103e" 
                      point_colour_shape                  point_colour_cont 
      "7ba29ebb629399902f7cd08e97415ea3" "da38c1cb899c3114a23740954f467f6e" 
                          tile_fill_cont                       tile_viridis 
      "ada1b3a46da926cf163bfa9960a7cf53" "f2261c5d5168fe0cea13f7a3f6323aea" 
                             tile_binned                           box_fill 
      "99f0580c69975d45ce2ff383766aeb08" "f48d22638a04bc640d411b42160f5ef5" 
                              box_colour                         bar_brewer 
      "4127383297e82dbf754081f62d16da83" "c64aefda92f56e1d9b6ca78cc730e5ac" 
                            density_fill                          labs_fill 
      "8c54164431ef5d30d007bdbe74be046e" "7c6e2ec8ab1eb63021c121365b3192d5" 
                             labs_colour                         facet_fill 
      "e04a0bb9f60cb73c231ce722f8c9d487" "c09e618afc534cca4ef653109e5f25ed" 
                          marginal_group                   interactive_fill 
      "f57c60815574f16989eca75980044487" "59ca98d6d61115207331c7c567b414a7" 
                   interactive_cont_fill 
      "48c151ca8fd714133336ee7a6d84eca9" 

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

