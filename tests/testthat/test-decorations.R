test_that(".grat_breaks always yields at least one break", {
  for (rng in list(
    c(-100, 100),
    c(0.3, 0.7),
    c(1.0000001, 1.0000002),
    c(5, 5)
  )) {
    expect_gte(length(vellumplot:::.grat_breaks(rng)), 1L)
  }
})
