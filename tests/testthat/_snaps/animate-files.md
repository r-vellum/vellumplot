# anim_frame() and anim_save() given the animation first and no file name show the order

    Code
      anim_frame(a, 3)
    Condition
      Error in `anim_frame()`:
      ! `anim_frame()` takes the file name first, then the animation.
      i Write `anim_frame(filename, animation, frame)`.
    Code
      anim_save(a, 3)
    Condition
      Error in `anim_save()`:
      ! `anim_save()` takes the file name first, then the animation.
      i Write `anim_save(filename, animation)`.
    Code
      anim_frame("x.png", 3)
    Condition
      Error in `anim_frame()`:
      ! `animation` must be a <vellum_animation> from `animate()`, not a number.

