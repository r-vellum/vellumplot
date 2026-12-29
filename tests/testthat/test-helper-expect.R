test_that("expect_near() passes within the absolute bound", {
  expect_success(expect_near(c(1, 2, 3), c(1.1, 2, 2.9), within = 0.2))
  expect_success(expect_near(c(10, 10.5), 10, within = 0.5))
})

test_that("expect_near() names the furthest element and both its values", {
  x <- c(1, 2, 3)
  expect_failure(
    expect_near(x, c(1, 2.5, 3.1), within = 0.2),
    "`x`\\[2\\] is 2, expected 2\\.5: 0\\.5 apart, more than 0\\.2\\."
  )
})

test_that("expect_near() compares a scalar expected with every element", {
  y <- c(5, 9, 6)
  expect_failure(
    expect_near(y, 5, within = 1),
    "`y`\\[2\\] is 9, expected 5: 4 apart"
  )
})

test_that("expect_near() matches an NA only with an NA in the same place", {
  expect_success(expect_near(c(1, NA), c(1, NA), within = 0.1))
  expect_success(expect_near(NA_real_, NA_real_, within = 0.1))
  z <- c(1, NA, 3)
  expect_failure(
    expect_near(z, c(1, 2, 3), within = 0.1),
    "`z`\\[2\\] is NA, expected 2\\."
  )
  expect_failure(
    expect_near(c(1, 2), c(1, NA), within = 0.1),
    "\\[2\\] is 2, expected NA\\."
  )
})

test_that("expect_near() passes two empty inputs and fails one", {
  expect_success(expect_near(numeric(), numeric(), within = 0.1))
  none <- numeric()
  expect_failure(
    expect_near(none, 1, within = 0.1),
    "`none` has 0 values, expected has 1\\."
  )
  expect_failure(
    expect_near(1, numeric(), within = 0.1),
    "has 1 values, expected has 0\\."
  )
})

test_that("expect_near() fails on mismatched lengths", {
  expect_failure(
    expect_near(c(1, 2, 3), c(1, 2), within = 0.1),
    "has 3 values, expected has 2\\."
  )
})

test_that("expect_near() flattens lists before comparing", {
  expect_success(expect_near(list(a = 1, b = 2), c(1, 2), within = 0.01))
})
