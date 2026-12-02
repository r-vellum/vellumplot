# a map rejects a secondary axis (VP-259)

    Code
      as_vellum_scene(scale_x_continuous(map, sec.axis = dup_axis()))
    Condition
      Error in `.check_sec_axis_compat()`:
      ! A secondary axis is only supported with the default Cartesian coordinate system.
      i A map (`coord_sf()`, or an sf layer) has no secondary axis: drop the `sec.axis`.

