# a map rejects a secondary axis (VP-259)

    Code
      as_vellum_scene(scale_x_continuous(map, sec.axis = dup_axis()))
    Condition
      Error in `.check_sec_axis_compat()`:
      ! A secondary axis is not supported on a map (`coord_sf()`, or an sf layer).
      i Secondary axes work with `coord_cartesian()` and `coord_fixed()`.
      i Drop the `sec.axis`.

