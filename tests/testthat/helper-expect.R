# Expectations shared across test files.

# `object` lies within `within` of `expected`, element by element, in the
# units both are in (px or mm). testthat's `tolerance` is relative: on a
# position it grows with the distance from the page origin, so 0.01 lets a
# caption at the right edge of a 6 in page sit 5 px off. A scalar
# `expected` is compared with every element of `object`.
expect_near <- function(object, expected, within, info = NULL) {
  act <- testthat::quasi_label(rlang::enquo(object), arg = "object")
  got <- unlist(act$val, use.names = FALSE)
  want <- unlist(expected, use.names = FALSE)
  ok <- length(got) > 0L &&
    (length(want) == 1L || length(want) == length(got))
  off <- if (ok) max(abs(got - want)) else NA_real_
  testthat::expect(
    isTRUE(off <= within),
    if (!ok) {
      sprintf(
        "%s has %d values, expected has %d.",
        act$lab,
        length(got),
        length(want)
      )
    } else {
      sprintf(
        "%s is up to %.4g from expected, more than %g.",
        act$lab,
        off,
        within
      )
    },
    info = info
  )
  invisible(act$val)
}
