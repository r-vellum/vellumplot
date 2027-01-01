test_that("anim_frame() takes the animation first with a warning, as anim_save() does", {
  a <- cars_pts(width = 2, height = 2) |>
    transition_states(cyl) |>
    quiet_animate(nframes = 3)
  f1 <- withr::local_tempfile(fileext = ".png")
  f2 <- withr::local_tempfile(fileext = ".png")
  anim_frame(f1, a, frame = 2)
  expect_warning(
    expect_identical(anim_frame(a, f2, frame = 2), f2),
    class = "vellumplot_anim_save_order"
  )
  expect_identical(
    readBin(f2, "raw", file.size(f2)),
    readBin(f1, "raw", file.size(f1))
  )
})

test_that("anim_frame() and anim_save() given the animation first and no file name show the order", {
  a <- cars_pts(width = 2, height = 2) |>
    transition_states(cyl) |>
    quiet_animate(nframes = 3)
  expect_snapshot(error = TRUE, {
    anim_frame(a, 3)
    anim_save(a, 3)
    anim_frame("x.png", 3)
  })
})
