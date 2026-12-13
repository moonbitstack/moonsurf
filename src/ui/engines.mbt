///|
/// Reference pixel-space layout engine emitting `@spec.SemanticNode` +
/// `@spec.DrawCmd` + `HitBox`es.
pub struct PixelEngine {
  line_height : Double
}

///|
pub fn PixelEngine::new(line_height~ : Double = 28.0) -> PixelEngine {
  { line_height, }
}

///|
fn rect_xywh(x : Double, y : Double, w : Double, h : Double) -> @moonmath.Rect {
  @moonmath.Rect::new(
    @moonmath.Vec2::new(Float::from_double(x), Float::from_double(y)),
    @moonmath.Vec2::new(Float::from_double(x + w), Float::from_double(y + h)),
  )
}

///|
fn kind_to_role(kind : WidgetKind) -> @spec.Role {
  match kind {
    Empty => @spec.Container
    Row => @spec.Row
    Column => @spec.Column
    Grid(_) => @spec.Grid
    Panel(_) => @spec.Panel
    Scroll => @spec.Scroll
    Tabs(..) => @spec.Tabs
    Modal(..) => @spec.Modal
    Split(..) => @spec.Split
    Heading(level~, ..) => @spec.Heading(level)
    Text(_) => @spec.Text
    Button(_) => @spec.Button
    Input(..) => @spec.TextInput
    TextArea(..) => @spec.TextArea
    Checkbox(..) => @spec.Checkbox
    Radio(..) => @spec.Radio
    Switch(..) => @spec.Switch
    Slider(..) => @spec.Slider
    Select(..) => @spec.Select
    List(..) => @spec.List
    Table(..) => @spec.Table
    Progress(..) => @spec.Progress
    Spinner(..) => @spec.Spinner
    Badge(_) => @spec.Badge
    Link(..) => @spec.Link
    Image(_) => @spec.Image
    ColorPicker(_) => @spec.ColorPicker
    Separator => @spec.Separator
    Spacer(..) => @spec.Container
    CanvasSlot(_) => @spec.CanvasSlot
    Pass3DSlot(..) => @spec.CanvasSlot
    Custom(w) => @spec.Role::Custom(w.widget_name())
  }
}

///|
fn node_text(kind : WidgetKind) -> (String, String, Bool) {
  match kind {
    Panel(title~) | Modal(title~, ..) => (title, "", false)
    Text(s) | Heading(text=s, ..) | Button(s) | Badge(s) => (s, "", false)
    Input(value~, placeholder~) => (placeholder, value, false)
    TextArea(value~, ..) => ("", value, false)
    Checkbox(label~, checked~) => (label, "", checked)
    Radio(label~, selected~) => (label, "", selected)
    Switch(checked~) => ("switch", "", checked)
    Slider(value~, ..) => ("slider", value.to_string(), false)
    Progress(fraction~, label~) =>
      (label, "\{(fraction * 100.0).round().to_int()}%", false)
    Spinner(label~, ..) => (label, "...", false)
    Link(label~, href~) => (label, href, false)
    ColorPicker(color~) => ("color", color, false)
    Tabs(labels~, active~) =>
      if active >= 0 && active < labels.length() {
        (labels[active], "", false)
      } else {
        ("tabs", "", false)
      }
    Select(items~, selected~) | List(items~, selected~) =>
      if selected >= 0 && selected < items.length() {
        (items[selected], "", false)
      } else {
        ("", "", false)
      }
    _ => ("", "", false)
  }
}

///|
fn measure_px(node : RenderNode, line_h : Double) -> (Double, Double) {
  let pad_x = node.style.padding.left + node.style.padding.right
  let pad_y = node.style.padding.top + node.style.padding.bottom
  let (w, h) = match node.kind {
    Spacer(width~, height~) => (width, height)
    Separator => (120.0, 2.0)
    Custom(widget) => widget.measure(line_h)
    _ =>
      if node.children.is_empty() {
        (160.0, line_h + pad_y)
      } else {
        let mut cw = 0.0
        let mut ch = 0.0
        for i, child in node.children {
          let (mw, mh) = measure_px(child, line_h)
          match node.kind {
            Row | Split(..) => {
              cw = cw + mw + (if i > 0 { node.style.gap } else { 0.0 })
              if mh > ch {
                ch = mh
              }
            }
            _ => {
              if mw > cw {
                cw = mw
              }
              ch = ch + mh + (if i > 0 { node.style.gap } else { 0.0 })
            }
          }
        }
        let header_h = match node.kind {
          Panel(_) | Modal(..) => 24.0
          _ => 0.0
        }
        (cw + pad_x, ch + pad_y + header_h)
      }
  }
  (node.style.width.unwrap_or(w), node.style.height.unwrap_or(h))
}

///|
fn layout_px(
  node : RenderNode,
  bounds : @moonmath.Rect,
  palette : Palette,
  focused : NodeId?,
  hovered : NodeId?,
  line_h : Double,
  boxes : Array[HitBox],
  custom_draws : Array[@spec.DrawCmd],
) -> @spec.SemanticNode {
  let is_focused = focused == Some(node.id)
  let is_hovered = hovered == Some(node.id)
  boxes.push({
    id: node.id,
    bounds,
    focusable: node.focusable,
    disabled: node.disabled,
  })
  match node.kind {
    Custom(w) => {
      for cmd in w.draw_pixel(bounds, palette, is_focused, is_hovered) {
        custom_draws.push(cmd)
      }
      return w.semantic(node.id, bounds, is_focused, node.disabled)
    }
    _ => ()
  }
  let bg = match node.style.bg {
    Some(c) => Some(c)
    None =>
      match node.kind {
        Button(_) =>
          Some(if is_hovered { palette.accent } else { palette.surface_alt })
        Panel(_) | Modal(..) => Some(palette.surface)
        Input(..) | TextArea(..) => Some(palette.surface)
        Badge(_) => Some(palette.accent)
        _ => None
      }
  }
  let fg = match node.style.fg {
    Some(c) => Some(c)
    None =>
      match node.kind {
        Badge(_) => Some(palette.accent_fg)
        _ => Some(palette.text)
      }
  }
  let border = if is_focused {
    Some(palette.focus_ring)
  } else {
    match node.style.border_color {
      Some(c) => Some(c)
      None =>
        if node.style.border != None {
          Some(palette.border)
        } else {
          None
        }
    }
  }
  let sem_style = @spec.SemStyle::new(
    bg~,
    fg~,
    border~,
    border_width=if is_focused {
      2.0
    } else if border is Some(_) {
      1.0
    } else {
      0.0
    },
    radius=node.style.radius,
    padding=node.style.padding.left,
  )
  let child_nodes : Array[@spec.SemanticNode] = []
  let pad = node.style.padding
  let top_off = match node.kind {
    Panel(_) | Modal(..) => 24.0
    _ => 0.0
  }
  let inner_x = bounds.min().x.to_double() + pad.left
  let inner_y = bounds.min().y.to_double() + pad.top + top_off
  let inner_w = bounds.width().to_double() - pad.left - pad.right
  let mut cursor_x = inner_x
  let mut cursor_y = inner_y
  for child in node.children {
    let (cw, ch) = measure_px(child, line_h)
    let rect = match node.kind {
      Row | Split(..) => {
        let r = rect_xywh(cursor_x, inner_y, cw, ch)
        cursor_x = cursor_x + cw + node.style.gap
        r
      }
      _ => {
        let w = if inner_w > 0.0 && child.style.width is None {
          inner_w
        } else {
          cw
        }
        let r = rect_xywh(inner_x, cursor_y, w, ch)
        cursor_y = cursor_y + ch + node.style.gap
        r
      }
    }
    child_nodes.push(
      layout_px(
        child, rect, palette, focused, hovered, line_h, boxes, custom_draws,
      ),
    )
  }
  let (label, value, checked) = node_text(node.kind)
  @spec.SemanticNode::new(
    node.id.value(),
    kind_to_role(node.kind),
    bounds,
    label~,
    value~,
    checked~,
    disabled=node.disabled,
    focused=is_focused,
    style=sem_style,
    children=child_nodes,
  )
}

///|
pub impl LayoutEngine for PixelEngine with fn render(
  self,
  root,
  viewport,
  palette,
  focused,
  hovered,
) {
  let boxes : Array[HitBox] = []
  let custom_draws : Array[@spec.DrawCmd] = []
  let bounds = rect_xywh(0.0, 0.0, viewport.width, viewport.height)
  let sem = layout_px(
    root,
    bounds,
    palette,
    focused,
    hovered,
    self.line_height,
    boxes,
    custom_draws,
  )
  let draw = @lower.semantic_to_draw([sem])
  for cmd in custom_draws {
    draw.push(cmd)
  }
  let frame = @spec.Frame::new(
    viewport,
    background=palette.bg,
    semantic=[sem],
    draw~,
  )
  (frame, boxes)
}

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
    fg=Some(if is_focused { palette.accent_fg } else { fg }),
    bg=Some(
      if is_focused {
        palette.accent
      } else if is_hovered {
        palette.surface_alt
      } else {
        bg
      },
    ),
    bold=node.style.bold || is_focused,
  )
  let border_style = @spec.CellStyle::new(
    fg=Some(
      if is_focused {
        palette.focus_ring
      } else {
        node.style.border_color.unwrap_or(palette.border)
      },
    ),
    bg=Some(bg),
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
  let base_style = @spec.CellStyle::new(
    fg=Some(palette.text),
    bg=Some(palette.bg),
  )
  let grid = @spec.CellGrid::new(cols, rows, style=base_style)
  let boxes : Array[HitBox] = []
  render_cells(root, grid, 0, 0, cols, rows, palette, focused, hovered, boxes)
  let frame = @spec.Frame::new(
    viewport,
    background=palette.bg,
    cells=Some(grid),
  )
  (frame, boxes)
}
