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
      "ac4f19d0624b8807886850a30da9a62d" "65d95d20b5e1712eefea43149b0e660b" 
                      point_colour_shape                  point_colour_cont 
      "e7cb5dd7fb33b1657b4c11529ae2e0f4" "d06ad9cc0662d1712670c83121bdb3b8" 
                          tile_fill_cont                       tile_viridis 
      "f8ffb1f7c99844a6f9f814f7c333dd70" "80bca8b7d694e3d663d5d7bf341858ee" 
                             tile_binned                           box_fill 
      "46837e1467c584286f6c17249f63dbf2" "d09887e405c3005aea4042c048a722f8" 
                              box_colour                         bar_brewer 
      "66c4d249596da8311bf724e2b6651b71" "abb7ca8230960b4b14552acebb1e3d98" 
                            density_fill                          labs_fill 
      "1a611bac2a60e6c4cc4340dd03c342ad" "0a352126648efb86fa51d648d36484db" 
                             labs_colour                         facet_fill 
      "cd1dd8dbd88a8a6cfee0ee076a9261c1" "538c6fa867b4e8d01384b86b8d822825" 
                          marginal_group                   interactive_fill 
      "c458f0e559c794d7a042f9ddbe7a72b5" "e515ab453988574623df2e7b7c3c689b" 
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

# scale_x/y_continuous(limits=) must be numbers, NA or a function

    Code
      scale_x_continuous(p, limits = c("a", "b"))
    Condition
      Error in `scale_x_continuous()`:
      ! `limits` must be a numeric vector, a function or `NULL`.
      i Got a character vector.
    Code
      scale_y_continuous(p, limits = as.Date(c("2020-01-01", "2020-02-01")))
    Condition
      Error in `scale_y_continuous()`:
      ! `limits` must be a numeric vector, a function or `NULL`.
      i Got a <Date> object.

# a function as continuous limits maps the trained range

    Code
      build_panels(scale_x_continuous(p, limits = function(r) "a"))
    Condition
      Error:
      ! The x scale's `limits` function must return two numbers.
      i It returned a string.

# a date scale refuses an interval it cannot step by when it is built

    Code
      scale_x_date(p, date_breaks = "1 fortnight")
    Condition
      Error in `scale_x_date()`:
      ! `date_breaks` must be an interval such as "1 month" or "2 weeks".
      x "1 fortnight" is not one.
      i Give a positive number and one of "day", "week", "month" or "year".
    Code
      scale_y_date(p, date_minor_breaks = "6 hours")
    Condition
      Error in `scale_y_date()`:
      ! `date_minor_breaks` must be an interval such as "1 month" or "2 weeks".
      x "6 hours" is not one.
      i Give a positive number and one of "day", "week", "month" or "year".
    Code
      scale_x_datetime(p, date_breaks = "1 DSTday")
    Condition
      Error in `scale_x_datetime()`:
      ! `date_breaks` must be an interval such as "1 month" or "2 weeks".
      x "1 DSTday" is not one.
      i Give a positive number and one of "sec", "min", "hour", "day", "week", "month" or "year".
    Code
      scale_x_time(p, date_minor_breaks = "x mins")
    Condition
      Error in `scale_x_time()`:
      ! `date_minor_breaks` must be an interval such as "30 mins" or "2 hours".
      x "x mins" is not one.
      i Give a positive number and one of "sec", "min", "hour", "day", "week", "month" or "year".
    Code
      scale_x_date(p, date_breaks = 14)
    Condition
      Error in `scale_x_date()`:
      ! `date_breaks` must be a single interval string, such as "1 week", or `NULL`.
      i Got a number.
    Code
      scale_x_time(p, date_breaks = 14)
    Condition
      Error in `scale_x_time()`:
      ! `date_breaks` must be a single interval string, such as "1 hour", or `NULL`.
      i Got a number.

