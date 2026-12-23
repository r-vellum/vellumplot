# element constructors reject values vellum cannot draw

    Code
      element_line(colour = "nope")
    Condition
      Error in `element_line()`:
      ! `colour` must be a colour (a name, a hex string or `NA`), a gradient or a pattern.
      x Not a colour: "nope".

---

    Code
      element_text(lineheight = -1)
    Condition
      Error in `element_text()`:
      ! `lineheight` must be a single non-negative finite number.

