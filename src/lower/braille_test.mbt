// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
test "braille canvas 2x4 resolution and half-block cells" {
  let canvas = @lower.BrailleCanvas::new(10, 5)
  assert_eq(canvas.dot_width(), 20)
  assert_eq(canvas.dot_height(), 20)
  canvas.draw_line(0, 0, 19, 19)
  canvas.draw_circle(10, 10, 5)
  let grid = canvas.to_cells()
  let mut lit = 0
  for r in 0..<grid.rows {
    for c in 0..<grid.cols {
      if grid[(c, r)].unwrap().glyph != " " {
        lit += 1
      }
    }
  }
  assert_true(lit > 5)

  let hb = @lower.half_block_cells(4, 4, fn(x, y) {
    @moonrgba.Color::rgb(x * 50, y * 50, 128)
  })
  assert_eq(hb.cols, 4)
  assert_eq(hb.rows, 2)
  assert_eq(hb[(0, 0)].unwrap().glyph, "▀")
}
