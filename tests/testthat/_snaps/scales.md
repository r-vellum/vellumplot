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
      "63c37aa7b65d2d492569e15b865154c7" "1c361de4b6a99a7b5658b7571b6526fe" 
                      point_colour_shape                  point_colour_cont 
      "388da3c6bc8c42aa6c78021e94250c6b" "afeb4fbaa9a883c32397789b034fb8ae" 
                          tile_fill_cont                       tile_viridis 
      "2da4eeafb1d24150e430536e79c83b50" "722548c9172eaf1291bf266605a5ca63" 
                             tile_binned                           box_fill 
      "d01f8831b80b9238c65b818dcae2a204" "074db021cbc3c3a3437b4259191d1057" 
                              box_colour                         bar_brewer 
      "e27c69487a2e9d70e2993353d6b4c1d1" "d94203850f0307f6af89a95fdf09581b" 
                            density_fill                          labs_fill 
      "3c5c3de3b7002732e0d45c5eb3de0b36" "39581f5e28f0a74271a3c8646e24ad39" 
                             labs_colour                         facet_fill 
      "cfe3df6883feeede8054e48173b59425" "1cf79fc891fc65a9ee284a4c907e06ef" 
                          marginal_group                   interactive_fill 
      "84d81e4308d046b488c22793f491830a" "05eee0e777ef437815869d87f3045f7a" 
                   interactive_cont_fill 
      "34f2515185a5473ade90e74dcb6abed3" 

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

