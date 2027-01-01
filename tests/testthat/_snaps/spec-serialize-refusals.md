# a refusal deep in the spec writer names as_spec() as its call

    Code
      as_spec(gradient)
    Condition
      Error in `as_spec()`:
      ! Cannot serialize params$fill.
      x a vellum_gradient value is not serializable (paint/function/opaque object).
      i The spec serializer supports a documented subset; see `?vellumplot::as_spec()`.
    Code
      as_spec(sec)
    Condition
      Error in `as_spec()`:
      ! Cannot serialize scale(y)$sec_axis$transform.
      x a transform given as an R function is not serializable; give it as a formula (`~ . * 2`) or a scales transform (`scales::transform_log10()`).
      i The spec serializer supports a documented subset; see `?vellumplot::as_spec()`.
    Code
      as_spec(closure)
    Condition
      Error in `as_spec()`:
      ! Cannot serialize stat_params$fun.
      x `fun` is a function that is not one of base R or stats; a spec holds a function by its name. Give it as a name (fun = "median") or as a base R or stats function.
      i The spec serializer supports a documented subset; see `?vellumplot::as_spec()`.

