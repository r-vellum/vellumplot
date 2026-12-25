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

