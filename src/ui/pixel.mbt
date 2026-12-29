///|
/// Layout and rendering kernel contract implemented by pixel (GUI) and cell-grid
/// (TUI) engines.
pub(open) trait LayoutEngine {
  fn render(
    Self,
    root : RenderNode,
    viewport : @spec.Viewport,
    palette : Palette,
    focused : NodeId?,
    hovered : NodeId?,
  ) -> (@spec.Frame, Array[HitBox])
}

///|
/// Reference pixel-space layout engine emitting `@spec.SemanticNode` +
/// `@spec.DrawCmd` + `HitBox`es, with optional external text metric callback
/// (e.g. backed by `@moonfont`).
pub struct PixelEngine {
  line_height : Double
  measure_text : ((String, Double) -> Double)?
}

///|
pub fn PixelEngine::new(
  line_height~ : Double = 28.0,
  measure_text? : (String, Double) -> Double,
) -> PixelEngine {
  { line_height, measure_text, }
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
    CanvasSlot(_) | Pass3DSlot(..) => @spec.CanvasSlot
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
fn measure_px(
  node : RenderNode,
  line_h : Double,
  measure_text : ((String, Double) -> Double)?,
) -> (Double, Double) {
  let pad_x = node.style.padding.left + node.style.padding.right
  let pad_y = node.style.padding.top + node.style.padding.bottom
  let (w, h) = match node.kind {
    Spacer(width~, height~) => (width, height)
    Separator => (120.0, 2.0)
    Custom(widget) => widget.measure(line_h)
    _ =>
      if node.children.is_empty() {
        let (lbl, val, _) = node_text(node.kind)
        let sample = if val.length() > lbl.length() { val } else { lbl }
        let text_w = match measure_text {
          Some(f) if sample.length() > 0 => f(sample, 14.0) + pad_x + 24.0
          _ => 160.0
        }
        (if text_w < 80.0 { 80.0 } else { text_w }, line_h + pad_y)
      } else {
        let mut cw = 0.0
        let mut ch = 0.0
        for i, child in node.children {
          let (mw, mh) = measure_px(child, line_h, measure_text)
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
  measure_text : ((String, Double) -> Double)?,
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
        Panel(_) | Modal(..) | Input(..) | TextArea(..) => Some(palette.surface)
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
    bg?,
    fg?,
    border?,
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
    let (cw, ch) = measure_px(child, line_h, measure_text)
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
        child, rect, palette, focused, hovered, line_h, measure_text, boxes, custom_draws,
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
    self.measure_text,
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
