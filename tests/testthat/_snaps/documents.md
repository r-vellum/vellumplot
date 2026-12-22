# render_all() words its path errors for plots

    Code
      render_all(list(p1, p2), d, workers = 1L)
    Condition
      Error in `render_all()`:
      ! `paths` is a directory, so `plots` must be named.
      i Each plot is written to '<name>.png' in it; otherwise give one path per plot.
    Code
      render_all(list(a = p1, p2), d, workers = 1L)
    Condition
      Error in `render_all()`:
      ! `paths` is a directory, so `plots` must be named.
      i Each plot is written to '<name>.png' in it; otherwise give one path per plot.
    Code
      render_all(list(p1, p2), "a.png", workers = 1L)
    Condition
      Error in `render_all()`:
      ! `paths` must have one entry per plot (2), not 1.

