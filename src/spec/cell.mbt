///|
/// Terminal underline decoration style.
#derive(Eq, Debug)
pub(all) enum UnderlineStyle {
  None
  Single
  Double
  Wavy
  Dotted
}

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
  underline_style : UnderlineStyle
  inverse : Bool
  link : String?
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
  self.underline_style == other.underline_style &&
  self.inverse == other.inverse &&
  self.link == other.link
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
    underline_style: None,
    inverse: false,
    link: None,
  }
}

///|
/// Construct a CellStyle with optional fields.
pub fn CellStyle::new(
  fg? : @moonrgba.Color,
  bg? : @moonrgba.Color,
  bold~ : Bool = false,
  dim~ : Bool = false,
  italic~ : Bool = false,
  underline~ : Bool = false,
  underline_style~ : UnderlineStyle = None,
  inverse~ : Bool = false,
  link? : String,
) -> CellStyle {
  let eff_style = if underline && underline_style == None {
    UnderlineStyle::Single
  } else {
    underline_style
  }
  {
    fg,
    bg,
    bold,
    dim,
    italic,
    underline: underline || eff_style != None,
    underline_style: eff_style,
    inverse,
    link,
  }
}

///|
/// Display column width of a Unicode scalar value (0 combining, 2 East Asian wide, 1 narrow).
pub fn char_cell_width(ch : Char) -> Int32 {
  let cp = ch.to_int()
  if cp == 0 || (cp >= 0x0300 && cp <= 0x036f) || (cp >= 0xfe00 && cp <= 0xfe0f) {
    0
  } else if (cp >= 0x1100 && cp <= 0x115f) ||
    (cp >= 0x2e80 && cp <= 0xa4cf) ||
    (cp >= 0xac00 && cp <= 0xd7a3) ||
    (cp >= 0xf900 && cp <= 0xfaff) ||
    (cp >= 0xfe10 && cp <= 0xfe6f) ||
    (cp >= 0xff01 && cp <= 0xff60) ||
    (cp >= 0xffe0 && cp <= 0xffe6) ||
    (cp >= 0x1f300 && cp <= 0x1faff) ||
    (cp >= 0x20000 && cp <= 0x3fffd) {
    2
  } else {
    1
  }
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
/// Index operator supporting `grid[(col, row)]`.
#alias("_[_]")
pub fn CellGrid::at(self : CellGrid, pos : (Int32, Int32)) -> Cell? {
  self.get(pos.0, pos.1)
}

///|
/// Clear orphaned halves when overwriting a wide character or continuation cell.
fn CellGrid::clear_wide_partner(
  self : CellGrid,
  col : Int32,
  row : Int32,
) -> Unit {
  let idx = row * self.cols + col
  let cur = self.cells[idx]
  if cur.width == 0 && col > 0 {
    self.cells[idx - 1] = Cell::blank(style=self.cells[idx - 1].style)
  } else if cur.width == 2 && col + 1 < self.cols {
    let nxt = self.cells[idx + 1]
    if nxt.width == 0 {
      self.cells[idx + 1] = Cell::blank(style=nxt.style)
    }
  }
}

///|
/// Write a cell at `(col, row)` if in bounds, preserving wide-char invariants.
pub fn CellGrid::set(
  self : CellGrid,
  col : Int32,
  row : Int32,
  cell : Cell,
) -> Unit {
  if col < 0 || row < 0 || col >= self.cols || row >= self.rows {
    return
  }
  self.clear_wide_partner(col, row)
  let idx = row * self.cols + col
  if cell.width == 2 {
    if col + 1 >= self.cols {
      self.cells[idx] = Cell::blank(style=cell.style)
      return
    }
    self.clear_wide_partner(col + 1, row)
    self.cells[idx] = cell
    self.cells[idx + 1] = { glyph: "", style: cell.style, width: 0, }
  } else {
    self.cells[idx] = cell
  }
}

///|
/// Draw a UTF-8 string starting at `(col, row)`, handling CJK double-width cells.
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
    let cw = char_cell_width(ch)
    if cw == 0 {
      continue
    }
    if x >= self.cols {
      break
    }
    if x >= 0 {
      self.set(x, row, { glyph: ch.to_string(), style, width: cw, })
    }
    x += cw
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
      self.set(c, r, cell)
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
