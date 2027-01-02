# summary() of a table reports its shape and how each column draws

    Code
      summary(vt)
    Message
      <VTable> 3x4 (3 rows, 4 columns)
      header: yes, text 9 pt
      
      -- columns 
      * name: text, centre
      * mean: text, right
      * trend: sparkline (line), 24 mm wide, 1 blank cell
      * streak: sparkline (winloss), 24 mm wide

---

    Code
      summary(theme_dark(vtable(head(mtcars[1:3]), header = FALSE)))
    Message
      <VTable> 6x3 (6 rows, 3 columns)
      header: no, text 9 pt
      
      -- columns 
      * mpg: text, right
      * cyl: text, right
      * disp: text, right
      theme: set

