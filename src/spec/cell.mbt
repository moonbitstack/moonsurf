///|
/// Text cell styling attributes for terminal and grid displays.
#derive(Debug)
pub(all) struct CellStyle {
  fg : @moonrgba.Color?
  bg : @moonrgba.Color?
  bold : Bool
  dim : Bool
  italic : Bool
  underline : Bool
  inverse : Bool
}

///|
/// Equality for CellStyle.
pub impl Eq for CellStyle with fn equal(self, other) {
  color_opt_eq(self.fg, other.fg) &&
  color_opt_eq(self.bg, other.bg) &&
  self.bold == other.bold &&
  self.dim == other.dim &&
  self.italic == other.italic &&
  self.underline == other.underline &&
  self.inverse == other.inverse
}

///|
fn color_eq(a : @moonrgba.Color, b : @moonrgba.Color) -> Bool {
  a.space == b.space &&
  a.x == b.x &&
  a.y == b.y &&
  a.z == b.z &&
  a.alpha == b.alpha
}

///|
fn color_opt_eq(a : @moonrgba.Color?, b : @moonrgba.Color?) -> Bool {
  match (a, b) {
    (None, None) => true
    (Some(x), Some(y)) => color_eq(x, y)
    _ => false
  }
}

///|
/// Default unstyled cell attributes.
pub fn CellStyle::default() -> CellStyle {
  {
    fg: None,
    bg: None,
    bold: false,
    dim: false,
    italic: false,
    underline: false,
    inverse: false,
  }
}

///|
/// Construct a CellStyle with optional fields.
pub fn CellStyle::new(
  fg~ : @moonrgba.Color? = None,
  bg~ : @moonrgba.Color? = None,
  bold~ : Bool = false,
  dim~ : Bool = false,
  italic~ : Bool = false,
  underline~ : Bool = false,
  inverse~ : Bool = false,
) -> CellStyle {
  { fg, bg, bold, dim, italic, underline, inverse, }
}

///|
/// One character cell in a grid.
#derive(Eq, Debug)
pub(all) struct Cell {
  glyph : String
  style : CellStyle
  width : Int32
}

///|
/// Construct a blank cell.
pub fn Cell::blank(style~ : CellStyle = CellStyle::default()) -> Cell {
  { glyph: " ", style, width: 1, }
}

///|
/// Rectangular character-cell buffer shared by TUI, Canvas/DOM monospace fallback, and SVG export.
#derive(Eq, Debug)
pub struct CellGrid {
  cols : Int32
  rows : Int32
  cells : Array[Cell]
}

///|
/// Create a blank CellGrid of `cols` by `rows`.
pub fn CellGrid::new(
  cols : Int32,
  rows : Int32,
  style~ : CellStyle = CellStyle::default(),
) -> CellGrid {
  let w = if cols < 0 { 0 } else { cols }
  let h = if rows < 0 { 0 } else { rows }
  let cells = Array::makei(w * h, fn(_) { Cell::blank(style~) })
  { cols: w, rows: h, cells, }
}

///|
/// Clear all cells in the grid.
pub fn CellGrid::clear(
  self : CellGrid,
  style~ : CellStyle = CellStyle::default(),
) -> Unit {
  let blank = Cell::blank(style~)
  for i in 0..<self.cells.length() {
    self.cells[i] = blank
  }
}

///|
/// Read a cell at `(col, row)`, returning None when out of bounds.
pub fn CellGrid::get(self : CellGrid, col : Int32, row : Int32) -> Cell? {
  if col < 0 || row < 0 || col >= self.cols || row >= self.rows {
    None
  } else {
    Some(self.cells[row * self.cols + col])
  }
}

///|
/// Write a cell at `(col, row)` if in bounds.
pub fn CellGrid::set(
  self : CellGrid,
  col : Int32,
  row : Int32,
  cell : Cell,
) -> Unit {
  if col >= 0 && row >= 0 && col < self.cols && row < self.rows {
    self.cells[row * self.cols + col] = cell
  }
}

///|
/// Draw a UTF-8 string starting at `(col, row)`, clipping at the right edge.
pub fn CellGrid::put_str(
  self : CellGrid,
  col : Int32,
  row : Int32,
  text : String,
  style~ : CellStyle = CellStyle::default(),
) -> Unit {
  if row < 0 || row >= self.rows {
    return
  }
  let mut x = col
  for ch in text {
    if x >= self.cols {
      break
    }
    if x >= 0 {
      self.set(x, row, { glyph: ch.to_string(), style, width: 1, })
    }
    x += 1
  }
}

///|
/// Fill a rectangular region of cells.
pub fn CellGrid::fill_rect(
  self : CellGrid,
  col : Int32,
  row : Int32,
  w : Int32,
  h : Int32,
  glyph~ : String = " ",
  style~ : CellStyle = CellStyle::default(),
) -> Unit {
  let c0 = if col < 0 { 0 } else { col }
  let r0 = if row < 0 { 0 } else { row }
  let c1 = if col + w > self.cols { self.cols } else { col + w }
  let r1 = if row + h > self.rows { self.rows } else { row + h }
  let cell : Cell = { glyph, style, width: 1, }
  for r in r0..<r1 {
    for c in c0..<c1 {
      self.cells[r * self.cols + c] = cell
    }
  }
}

///|
/// Return `(col, row, cell)` coordinates that differ from `prev`.
pub fn CellGrid::diff(
  self : CellGrid,
  prev : CellGrid,
) -> Array[(Int32, Int32, Cell)] {
  let out : Array[(Int32, Int32, Cell)] = []
  for r in 0..<self.rows {
    for c in 0..<self.cols {
      let cur = self.cells[r * self.cols + c]
      match prev.get(c, r) {
        Some(old) => if cur != old { out.push((c, r, cur)) }
        None => out.push((c, r, cur))
      }
    }
  }
  out
}
