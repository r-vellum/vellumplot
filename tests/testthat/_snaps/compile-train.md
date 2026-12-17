# a transformed continuous scale refuses dates, as ggplot2

    Code
      build_panels(scale_x_reverse(mark_point(vplot(d), x = day, y = y)))
    Condition
      Error:
      ! The x scale's "reverse" transform cannot map <Date> values.
      i To reverse a date axis, give `scale_x_date()` descending `limits`.
    Code
      build_panels(scale_y_log10(mark_point(vplot(d), x = y, y = as.POSIXct(day))))
    Condition
      Error:
      ! The y scale's "log10" transform cannot map <POSIXct> values.
      i Use `scale_y_datetime()` for a date axis.

