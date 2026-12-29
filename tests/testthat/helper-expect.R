# Expectations shared across test files.

# `object` lies within `within` of `expected`, element by element, in the
# units both are in (px or mm). testthat's `tolerance` is relative: on a
# position it grows with the distance from the page origin, so 0.01 lets a
# caption at the right edge of a 6 in page sit 5 px off. A scalar
# `expected` is compared with every element of `object`.
#
# An NA matches only an NA in the same place; an NA against a number fails
# and names the element. Two empty inputs pass; an empty `object` against a
# non-empty `expected` (a scalar included) fails, because a test that
# compares a measure with a bound means the measure to exist. On failure the
# message names the element furthest from expected and both its values.
expect_near <- function(object, expected, within, info = NULL) {
  act <- testthat::quasi_label(rlang::enquo(object), arg = "object")
  got <- unlist(act$val, use.names = FALSE)
  want <- unlist(expected, use.names = FALSE)
  n_got <- length(got)
  n_want <- length(want)

  if (n_got == 0L && n_want == 0L) {
    testthat::expect(TRUE, "", info = info)
    return(invisible(act$val))
  }
  if (n_got == 0L || !(n_want == 1L || n_want == n_got)) {
    testthat::expect(
      FALSE,
      sprintf(
        "%s has %d values, expected has %d.",
        act$lab,
        n_got,
        n_want
      ),
      info = info
    )
    return(invisible(act$val))
  }

  want <- rep_len(want, n_got)
  na_got <- is.na(got)
  na_want <- is.na(want)
  na_odd <- which(na_got != na_want)
  if (length(na_odd) > 0L) {
    i <- na_odd[[1L]]
    testthat::expect(
      FALSE,
      sprintf(
        "%s[%d] is %s, expected %s.",
        act$lab,
        i,
        format(got[[i]], digits = 6L),
        format(want[[i]], digits = 6L)
      ),
      info = info
    )
    return(invisible(act$val))
  }

  gap <- abs(got - want)
  gap[na_got] <- 0
  i <- which.max(gap)
  testthat::expect(
    gap[[i]] <= within,
    sprintf(
      "%s[%d] is %s, expected %s: %.4g apart, more than %g.",
      act$lab,
      i,
      format(got[[i]], digits = 6L),
      format(want[[i]], digits = 6L),
      gap[[i]],
      within
    ),
    info = info
  )
  invisible(act$val)
}
