// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// Sub-character 2x4 Unicode Braille dot matrix (`U+2800..U+28FF`) giving
/// 8x spatial resolution per terminal cell for vector lines and plots.
pub struct BrailleCanvas {
  cols : Int32
  rows : Int32
  bits : Array[Int32]
}

///|
/// Create a blank `BrailleCanvas` sized to `cols` by `rows` terminal cells.
/// Effective dot resolution is `(cols * 2)` by `(rows * 4)`.
pub fn BrailleCanvas::new(cols : Int32, rows : Int32) -> BrailleCanvas {
  let w = if cols < 0 { 0 } else { cols }
  let h = if rows < 0 { 0 } else { rows }
  { cols: w, rows: h, bits: Array::make(w * h, 0), }
}

///|
/// Effective dot width (`cols * 2`).
pub fn BrailleCanvas::dot_width(self : BrailleCanvas) -> Int32 {
  self.cols * 2
}

///|
/// Effective dot height (`rows * 4`).
pub fn BrailleCanvas::dot_height(self : BrailleCanvas) -> Int32 {
  self.rows * 4
}

///|
/// Turn on the Braille dot at pixel coordinate `(px, py)`.
pub fn BrailleCanvas::set_dot(
  self : BrailleCanvas,
  px : Int32,
  py : Int32,
) -> Unit {
  if px < 0 || py < 0 || px >= self.cols * 2 || py >= self.rows * 4 {
    return
  }
  let cx = px / 2
  let cy = py / 4
  let lx = px % 2
  let ly = py % 4
  let mask = match (lx, ly) {
    (0, 0) => 0x01
    (0, 1) => 0x02
    (0, 2) => 0x04
    (1, 0) => 0x08
    (1, 1) => 0x10
    (1, 2) => 0x20
    (0, 3) => 0x40
    _ => 0x80
  }
  let idx = cy * self.cols + cx
  self.bits[idx] = self.bits[idx] | mask
}

///|
/// Rasterize a line segment between `(x0, y0)` and `(x1, y1)` using Bresenham.
pub fn BrailleCanvas::draw_line(
  self : BrailleCanvas,
  x0 : Int32,
  y0 : Int32,
  x1 : Int32,
  y1 : Int32,
) -> Unit {
  let mut x = x0
  let mut y = y0
  let dx = (x1 - x0).abs()
  let dy = -(y1 - y0).abs()
  let sx = if x0 < x1 { 1 } else { -1 }
  let sy = if y0 < y1 { 1 } else { -1 }
  let mut err = dx + dy
  while true {
    self.set_dot(x, y)
    if x == x1 && y == y1 {
      break
    }
    let e2 = err * 2
    if e2 >= dy {
      err += dy
      x += sx
    }
    if e2 <= dx {
      err += dx
      y += sy
    }
  }
}

///|
/// Rasterize a circle outline centered at `(cx, cy)` with radius `r`.
pub fn BrailleCanvas::draw_circle(
  self : BrailleCanvas,
  cx : Int32,
  cy : Int32,
  r : Int32,
) -> Unit {
  if r <= 0 {
    self.set_dot(cx, cy)
    return
  }
  let mut x = r
  let mut y = 0
  let mut d = 1 - r
  while x >= y {
    self.set_dot(cx + x, cy + y)
    self.set_dot(cx + y, cy + x)
    self.set_dot(cx - y, cy + x)
    self.set_dot(cx - x, cy + y)
    self.set_dot(cx - x, cy - y)
    self.set_dot(cx - y, cy - x)
    self.set_dot(cx + y, cy - x)
    self.set_dot(cx + x, cy - y)
    y += 1
    if d < 0 {
      d += 2 * y + 1
    } else {
      x -= 1
      d += 2 * (y - x) + 1
    }
  }
}

///|
/// Convert the dot matrix into a `@spec.CellGrid` using Braille code points.
pub fn BrailleCanvas::to_cells(
  self : BrailleCanvas,
  fg~ : @moonrgba.Color = @moonrgba.Color::rgb(226, 232, 240),
  bg? : @moonrgba.Color,
) -> @spec.CellGrid {
  let style = @spec.CellStyle::new(fg~, bg?)
  let grid = @spec.CellGrid::new(self.cols, self.rows, style~)
  for r in 0..<self.rows {
    for c in 0..<self.cols {
      let mask = self.bits[r * self.cols + c]
      if mask != 0 {
        let ch = (0x2800 + mask).unsafe_to_char()
        grid.set(c, r, { glyph: ch.to_string(), style, width: 1, })
      }
    }
  }
  grid
}

///|
/// Convert a pixel buffer `(width x height)` into a `1x2` half-block (`▀`)
/// truecolor `CellGrid` where foreground is the top pixel and background is the bottom pixel.
pub fn half_block_cells(
  width : Int32,
  height : Int32,
  pixel_at : (Int32, Int32) -> @moonrgba.Color,
) -> @spec.CellGrid {
  let cols = if width < 0 { 0 } else { width }
  let rows = if height <= 0 { 0 } else { (height + 1) / 2 }
  let grid = @spec.CellGrid::new(cols, rows)
  for r in 0..<rows {
    let py_top = r * 2
    let py_bot = py_top + 1
    for c in 0..<cols {
      let top = pixel_at(c, py_top)
      let bot = if py_bot < height { pixel_at(c, py_bot) } else { top }
      grid.set(c, r, {
        glyph: "▀",
        style: @spec.CellStyle::new(fg=top, bg=bot),
        width: 1,
      })
    }
  }
  grid
}
