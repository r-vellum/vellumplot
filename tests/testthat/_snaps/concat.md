# compose_annotation(alt =) sets the composition's alt text

    Code
      compose_annotation(hconcat(a, b), alt = c("a", "b"))
    Condition
      Error in `compose_annotation()`:
      ! `alt` must be a single string, not a character vector.
    Code
      compose_annotation(hconcat(a, b), alt = quote(x^2))
    Condition
      Error in `compose_annotation()`:
      ! `alt` must be a single string, not a call.

