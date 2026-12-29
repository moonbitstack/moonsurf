///|
/// Reference character-grid layout engine emitting `@spec.CellGrid` + `HitBox`es.
pub struct CellEngine {}

///|
pub fn CellEngine::new() -> CellEngine {
  CellEngine::{ }
}

///|
fn draw_box_border(
  grid : @spec.CellGrid,
  x : Int32,
  y : Int32,
  w : Int32,
  h : Int32,
  border : BorderStyle,
  style : @spec.CellStyle,
  title : String,
) -> Unit {
  if border == None || w < 2 || h < 2 {
    return
  }
  let (tl, tr, bl, br, hz, vt) = match border {
    Rounded => ("╭", "╮", "╰", "╯", "─", "│")
    Double => ("╔", "╗", "╚", "╝", "═", "║")
    Heavy => ("┏", "┓", "┗", "┛", "━", "┃")
    Dashed => ("┌", "┐", "└", "┘", "┄", "┆")
    _ => ("┌", "┐", "└", "┘", "─", "│")
  }
  grid.put_str(x, y, tl, style~)
  grid.put_str(x + w - 1, y, tr, style~)
  grid.put_str(x, y + h - 1, bl, style~)
  grid.put_str(x + w - 1, y + h - 1, br, style~)
  for cx in (x + 1)..<(x + w - 1) {
    grid.put_str(cx, y, hz, style~)
    grid.put_str(cx, y + h - 1, hz, style~)
  }
  for cy in (y + 1)..<(y + h - 1) {
    grid.put_str(x, cy, vt, style~)
    grid.put_str(x + w - 1, cy, vt, style~)
  }
  if !title.is_empty() && w > 4 {
    grid.put_str(x + 2, y, " " + title + " ", style~)
  }
}

///|
fn cell_height(node : RenderNode) -> Int32 {
  if node.children.is_empty() {
    match node.kind {
      Panel(_) | Modal(..) => 3
      _ => 1
    }
  } else {
    let mut sum = 0
    for c in node.children {
      let ch = cell_height(c)
      match node.kind {
        Row | Split(..) => if ch > sum { sum = ch }
        _ => sum = sum + ch
      }
    }
    let border_pad = if node.style.border != None { 2 } else { 0 }
    sum + border_pad
  }
}

///|
fn render_cells(
  node : RenderNode,
  grid : @spec.CellGrid,
  x : Int32,
  y : Int32,
  w : Int32,
  h : Int32,
  palette : Palette,
  focused : NodeId?,
  hovered : NodeId?,
  boxes : Array[HitBox],
) -> Unit {
  if w <= 0 || h <= 0 {
    return
  }
  let is_focused = focused == Some(node.id)
  let is_hovered = hovered == Some(node.id)
  boxes.push({
    id: node.id,
    bounds: rect_xywh(
      x.to_double(),
      y.to_double(),
      w.to_double(),
      h.to_double(),
    ),
    focusable: node.focusable,
    disabled: node.disabled,
  })
  let fg = node.style.fg.unwrap_or(palette.text)
  let bg = node.style.bg.unwrap_or(palette.bg)
  let cell_style = @spec.CellStyle::new(
    fg=if is_focused { palette.accent_fg } else { fg },
    bg=if is_focused {
      palette.accent
    } else if is_hovered {
      palette.surface_alt
    } else {
      bg
    },
    bold=node.style.bold || is_focused,
  )
  let border_style = @spec.CellStyle::new(
    fg=if is_focused {
      palette.focus_ring
    } else {
      node.style.border_color.unwrap_or(palette.border)
    },
    bg~,
  )
  let title = match node.kind {
    Panel(title~) | Modal(title~, ..) => title
    _ => ""
  }
  draw_box_border(grid, x, y, w, h, node.style.border, border_style, title)

  let inset = if node.style.border != None && w >= 2 && h >= 2 { 1 } else { 0 }
  let ix = x + inset
  let iy = y + inset
  let iw = w - inset * 2
  let ih = h - inset * 2

  match node.kind {
    Button(label) => grid.put_str(ix, iy, "[ " + label + " ]", style=cell_style)
    Checkbox(label~, checked~) => {
      let mark = if checked { "[x] " } else { "[ ] " }
      grid.put_str(ix, iy, mark + label, style=cell_style)
    }
    Radio(label~, selected~) => {
      let mark = if selected { "(*) " } else { "( ) " }
      grid.put_str(ix, iy, mark + label, style=cell_style)
    }
    Switch(checked~) =>
      grid.put_str(
        ix,
        iy,
        if checked {
          "[ON ]"
        } else {
          "[OFF]"
        },
        style=cell_style,
      )
    Input(value~, placeholder~) => {
      let shown = if value.is_empty() { placeholder } else { value }
      grid.put_str(ix, iy, "> " + shown, style=cell_style)
    }
    Text(s) | Heading(text=s, ..) | Badge(s) =>
      grid.put_str(ix, iy, s, style=cell_style)
    Separator =>
      for cx in ix..<(ix + iw) {
        grid.put_str(cx, iy, "─", style=border_style)
      }
    Custom(w) =>
      w.draw_cells(grid, ix, iy, iw, ih, palette, is_focused, is_hovered)
    _ => ()
  }

  if !node.children.is_empty() && iw > 0 && ih > 0 {
    let mut cx = ix
    let mut cy = iy
    let count = node.children.length()
    for i, child in node.children {
      match node.kind {
        Row | Split(..) => {
          let cw = if i == count - 1 { ix + iw - cx } else { iw / count }
          render_cells(
            child, grid, cx, iy, cw, ih, palette, focused, hovered, boxes,
          )
          cx = cx + cw
        }
        _ => {
          let ch = cell_height(child)
          render_cells(
            child, grid, ix, cy, iw, ch, palette, focused, hovered, boxes,
          )
          cy = cy + ch
        }
      }
    }
  }
}

///|
pub impl LayoutEngine for CellEngine with fn render(
  _self,
  root,
  viewport,
  palette,
  focused,
  hovered,
) {
  let cols = if viewport.cols > 0 { viewport.cols } else { 80 }
  let rows = if viewport.rows > 0 { viewport.rows } else { 24 }
  let base_style = @spec.CellStyle::new(fg=palette.text, bg=palette.bg)
  let grid = @spec.CellGrid::new(cols, rows, style=base_style)
  let boxes : Array[HitBox] = []
  render_cells(root, grid, 0, 0, cols, rows, palette, focused, hovered, boxes)
  let frame = @spec.Frame::new(viewport, background=palette.bg, cells=grid)
  (frame, boxes)
}
