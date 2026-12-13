///|
/// Unified widget/container discriminant shared by GUI and TUI layout engines.
pub(all) enum WidgetKind {
  Empty
  Row
  Column
  Grid(columns~ : Int32)
  Panel(title~ : String)
  Scroll
  Tabs(labels~ : Array[String], active~ : Int32)
  Modal(title~ : String, open~ : Bool)
  Split(vertical~ : Bool, ratio~ : Double)
  Text(String)
  Heading(level~ : Int32, text~ : String)
  Button(String)
  Input(value~ : String, placeholder~ : String)
  TextArea(value~ : String, rows~ : Int32)
  Checkbox(label~ : String, checked~ : Bool)
  Radio(label~ : String, selected~ : Bool)
  Switch(checked~ : Bool)
  Slider(value~ : Double, low~ : Double, high~ : Double)
  Select(items~ : Array[String], selected~ : Int32)
  List(items~ : Array[String], selected~ : Int32)
  Table(
    headers~ : Array[String],
    rows~ : Array[Array[String]],
    selected~ : Int32,
  )
  Progress(fraction~ : Double, label~ : String)
  Spinner(phase~ : Double, label~ : String)
  Badge(String)
  Link(label~ : String, href~ : String)
  Image(id~ : String)
  ColorPicker(color~ : String)
  Separator
  Spacer(width~ : Double, height~ : Double)
  CanvasSlot(id~ : String)
  Pass3DSlot(id~ : String, scene_tag~ : String)
  Custom(&Widget)
}

///|
pub impl Eq for WidgetKind with fn equal(self, other) {
  match (self, other) {
    (Empty, Empty)
    | (Row, Row)
    | (Column, Column)
    | (Scroll, Scroll)
    | (Separator, Separator) => true
    (Grid(columns=a), Grid(columns=b)) => a == b
    (Panel(title=a), Panel(title=b)) => a == b
    (Tabs(labels=la, active=aa), Tabs(labels=lb, active=ab)) =>
      la == lb && aa == ab
    (Modal(title=ta, open=oa), Modal(title=tb, open=ob)) => ta == tb && oa == ob
    (Split(vertical=va, ratio=ra), Split(vertical=vb, ratio=rb)) =>
      va == vb && ra == rb
    (Text(a), Text(b)) => a == b
    (Heading(level=la, text=ta), Heading(level=lb, text=tb)) =>
      la == lb && ta == tb
    (Button(a), Button(b)) => a == b
    (Input(value=va, placeholder=pa), Input(value=vb, placeholder=pb)) =>
      va == vb && pa == pb
    (TextArea(value=va, rows=ra), TextArea(value=vb, rows=rb)) =>
      va == vb && ra == rb
    (Checkbox(label=la, checked=ca), Checkbox(label=lb, checked=cb)) =>
      la == lb && ca == cb
    (Radio(label=la, selected=sa), Radio(label=lb, selected=sb)) =>
      la == lb && sa == sb
    (Switch(checked=a), Switch(checked=b)) => a == b
    (Slider(value=va, low=la, high=ha), Slider(value=vb, low=lb, high=hb)) =>
      va == vb && la == lb && ha == hb
    (Select(items=ia, selected=sa), Select(items=ib, selected=sb)) =>
      ia == ib && sa == sb
    (List(items=ia, selected=sa), List(items=ib, selected=sb)) =>
      ia == ib && sa == sb
    (
      Table(headers=ha, rows=ra, selected=sa),
      Table(headers=hb, rows=rb, selected=sb),
    ) => ha == hb && ra == rb && sa == sb
    (Progress(fraction=fa, label=la), Progress(fraction=fb, label=lb)) =>
      fa == fb && la == lb
    (Spinner(phase=pa, label=la), Spinner(phase=pb, label=lb)) =>
      pa == pb && la == lb
    (Badge(a), Badge(b)) => a == b
    (Link(label=la, href=ha), Link(label=lb, href=hb)) => la == lb && ha == hb
    (Image(id=a), Image(id=b)) => a == b
    (ColorPicker(color=a), ColorPicker(color=b)) => a == b
    (Spacer(width=wa, height=ha), Spacer(width=wb, height=hb)) =>
      wa == wb && ha == hb
    (CanvasSlot(id=a), CanvasSlot(id=b)) => a == b
    (Pass3DSlot(id=ia, scene_tag=sa), Pass3DSlot(id=ib, scene_tag=sb)) =>
      ia == ib && sa == sb
    (Custom(a), Custom(b)) => a.widget_name() == b.widget_name()
    _ => false
  }
}

///|
/// Msg-erased render tree passed to object-safe `LayoutEngine` implementations.
pub(all) struct RenderNode {
  id : NodeId
  kind : WidgetKind
  style : Style
  disabled : Bool
  focusable : Bool
  tooltip : String?
  children : Array[RenderNode]
}

///|
/// Declarative UI tree node carrying unified style and event listeners.
pub struct Node[Msg] {
  id : NodeId
  kind : WidgetKind
  style : Style
  disabled : Bool
  focusable : Bool
  tooltip : String?
  listeners : Array[Listener[Msg]]
  children : Array[Node[Msg]]
}

///|
pub fn[Msg] Node::new(
  id : NodeId,
  kind : WidgetKind,
  style~ : Style = Style::default(),
  disabled~ : Bool = false,
  focusable~ : Bool = false,
  tooltip~ : String? = None,
  children~ : Array[Node[Msg]] = [],
) -> Node[Msg] {
  { id, kind, style, disabled, focusable, tooltip, listeners: [], children, }
}

///|
pub fn[Msg] Node::with_style(self : Node[Msg], style : Style) -> Node[Msg] {
  { ..self, style, }
}

///|
pub fn[Msg] Node::with_disabled(self : Node[Msg], disabled : Bool) -> Node[Msg] {
  { ..self, disabled, }
}

///|
pub fn[Msg] Node::with_tooltip(self : Node[Msg], tooltip : String) -> Node[Msg] {
  { ..self, tooltip: Some(tooltip), }
}

///|
pub fn[Msg] Node::with_focusable(
  self : Node[Msg],
  focusable : Bool,
) -> Node[Msg] {
  { ..self, focusable, }
}

///|
pub fn[Msg] Node::to_render(self : Node[Msg]) -> RenderNode {
  {
    id: self.id,
    kind: self.kind,
    style: self.style,
    disabled: self.disabled,
    focusable: self.focusable,
    tooltip: self.tooltip,
    children: self.children.map(fn(c) { c.to_render() }),
  }
}

///|
pub fn[Msg] Node::listen(
  self : Node[Msg],
  kind : EventKind,
  handler : (EventCtx, UiEvent) -> Msg?,
  phase~ : Phase = Bubble,
) -> Node[Msg] {
  let next = self.listeners.copy()
  next.push(Listener::new(kind, handler, phase~))
  { ..self, listeners: next, }
}

///|
pub fn[Msg] Node::on_click(
  self : Node[Msg],
  handler : (EventCtx) -> Msg,
) -> Node[Msg] {
  self.listen(Click, fn(ctx, _ev) { Some(handler(ctx)) })
}

///|
pub fn[Msg] Node::on_click_msg(self : Node[Msg], msg : Msg) -> Node[Msg] {
  self.listen(Click, fn(_ctx, _ev) { Some(msg) })
}

///|
pub fn[Msg] Node::on_toggle(
  self : Node[Msg],
  handler : (Bool) -> Msg,
) -> Node[Msg] {
  self.listen(Toggle, fn(_ctx, ev) {
    match ev {
      Toggle(checked~, ..) => Some(handler(checked))
      _ => None
    }
  })
}

///|
pub fn[Msg] Node::on_change(
  self : Node[Msg],
  handler : (String) -> Msg,
) -> Node[Msg] {
  self.listen(Change, fn(_ctx, ev) {
    match ev {
      Change(text~, ..) => Some(handler(text))
      _ => None
    }
  })
}

///|
pub fn[Msg] Node::on_submit(
  self : Node[Msg],
  handler : (String) -> Msg,
) -> Node[Msg] {
  self.listen(Submit, fn(_ctx, ev) {
    match ev {
      Submit(text~, ..) => Some(handler(text))
      _ => None
    }
  })
}

///|
pub fn[Msg] Node::on_select(
  self : Node[Msg],
  handler : (Int32) -> Msg,
) -> Node[Msg] {
  self.listen(Select, fn(_ctx, ev) {
    match ev {
      Select(index~, ..) => Some(handler(index))
      _ => None
    }
  })
}

///|
pub fn[Msg] Node::on_slide(
  self : Node[Msg],
  handler : (Double) -> Msg,
) -> Node[Msg] {
  self.listen(Slide, fn(_ctx, ev) {
    match ev {
      Slide(value~, ..) => Some(handler(value))
      _ => None
    }
  })
}

///|
pub fn[Msg] Node::on_key(
  self : Node[Msg],
  handler : (EventCtx, @spec.Key, @spec.Modifiers) -> Msg?,
) -> Node[Msg] {
  self.listen(KeyDown, fn(ctx, ev) {
    match ev {
      KeyDown(key~, mods~, ..) => handler(ctx, key, mods)
      _ => None
    }
  })
}

///|
pub fn[Msg] Node::on_pointer(
  self : Node[Msg],
  handler : (EventCtx, @spec.PointerKind, Double, Double) -> Msg?,
) -> Node[Msg] {
  self.listen(Pointer, fn(ctx, ev) {
    match ev {
      Pointer(kind~, x~, y~, ..) => handler(ctx, kind, x, y)
      _ => None
    }
  })
}

///|
pub fn[Msg] Node::on_scroll(
  self : Node[Msg],
  handler : (EventCtx, Double, Double) -> Msg?,
) -> Node[Msg] {
  self.listen(Scroll, fn(ctx, ev) {
    match ev {
      Scroll(dx~, dy~, ..) => handler(ctx, dx, dy)
      _ => None
    }
  })
}

///|
pub fn[Msg] Node::on_focus(self : Node[Msg], msg : Msg) -> Node[Msg] {
  self.listen(Focus, fn(_ctx, _ev) { Some(msg) })
}

///|
pub fn[Msg] Node::on_blur(self : Node[Msg], msg : Msg) -> Node[Msg] {
  self.listen(Blur, fn(_ctx, _ev) { Some(msg) })
}

///|
pub fn[Msg] Node::on_ime_preedit(
  self : Node[Msg],
  handler : (EventCtx, String, Int32, Int32) -> Msg?,
) -> Node[Msg] {
  self.listen(ImePreedit, fn(ctx, ev) {
    match ev {
      ImePreedit(text~, cursor_start~, cursor_end~) =>
        handler(ctx, text, cursor_start, cursor_end)
      _ => None
    }
  })
}

///|
pub fn[Msg] Node::on_ime_commit(
  self : Node[Msg],
  handler : (EventCtx, String) -> Msg?,
) -> Node[Msg] {
  self.listen(ImeCommit, fn(ctx, ev) {
    match ev {
      ImeCommit(text) => handler(ctx, text)
      _ => None
    }
  })
}

///|
pub fn[Msg] Node::on_file_drop(
  self : Node[Msg],
  handler : (EventCtx, Array[String], Double, Double) -> Msg?,
) -> Node[Msg] {
  self.listen(FileDrop, fn(ctx, ev) {
    match ev {
      FileDrop(paths~, x~, y~) => handler(ctx, paths, x, y)
      _ => None
    }
  })
}

///|
pub fn[Msg] Node::on_capture(
  self : Node[Msg],
  kind : EventKind,
  handler : (EventCtx, UiEvent) -> Msg?,
) -> Node[Msg] {
  self.listen(kind, handler, phase=Capture)
}

///|
pub fn[Msg] empty(id : String) -> Node[Msg] {
  Node::new(NodeId::new(id), Empty)
}

///|
pub fn[Msg] row(
  id : String,
  children : Array[Node[Msg]],
  style~ : Style = Style::default(),
) -> Node[Msg] {
  Node::new(NodeId::new(id), Row, style~, children~)
}

///|
pub fn[Msg] col(
  id : String,
  children : Array[Node[Msg]],
  style~ : Style = Style::default(),
) -> Node[Msg] {
  Node::new(NodeId::new(id), Column, style~, children~)
}

///|
pub fn[Msg] grid(
  id : String,
  columns : Int32,
  children : Array[Node[Msg]],
  style~ : Style = Style::default(),
) -> Node[Msg] {
  Node::new(NodeId::new(id), Grid(columns~), style~, children~)
}

///|
pub fn[Msg] panel(
  id : String,
  title : String,
  children : Array[Node[Msg]],
  style~ : Style = Style::default().with_border(Rounded),
) -> Node[Msg] {
  Node::new(NodeId::new(id), Panel(title~), style~, children~)
}

///|
pub fn[Msg] scroll(
  id : String,
  children : Array[Node[Msg]],
  style~ : Style = Style::default(),
) -> Node[Msg] {
  Node::new(NodeId::new(id), Scroll, style~, focusable=true, children~)
}

///|
pub fn[Msg] tabs(
  id : String,
  labels : Array[String],
  active~ : Int32 = 0,
  style~ : Style = Style::default(),
) -> Node[Msg] {
  Node::new(NodeId::new(id), Tabs(labels~, active~), style~, focusable=true)
}

///|
pub fn[Msg] modal(
  id : String,
  title : String,
  open~ : Bool = true,
  children~ : Array[Node[Msg]] = [],
  style~ : Style = Style::default().with_border(Double),
) -> Node[Msg] {
  Node::new(NodeId::new(id), Modal(title~, open~), style~, children~)
}

///|
pub fn[Msg] split(
  id : String,
  first : Node[Msg],
  second : Node[Msg],
  vertical~ : Bool = false,
  ratio~ : Double = 0.5,
  style~ : Style = Style::default(),
) -> Node[Msg] {
  Node::new(NodeId::new(id), Split(vertical~, ratio~), style~, children=[
    first, second,
  ])
}

///|
pub fn[Msg] text(
  id : String,
  content : String,
  style~ : Style = Style::default(),
) -> Node[Msg] {
  Node::new(NodeId::new(id), Text(content), style~)
}

///|
pub fn[Msg] heading(
  id : String,
  content : String,
  level~ : Int32 = 1,
  style~ : Style = Style::default().with_bold(true),
) -> Node[Msg] {
  Node::new(NodeId::new(id), Heading(level~, text=content), style~)
}

///|
pub fn[Msg] button(
  id : String,
  label : String,
  style~ : Style = Style::default(),
) -> Node[Msg] {
  Node::new(NodeId::new(id), Button(label), style~, focusable=true)
}

///|
pub fn[Msg] input(
  id : String,
  value : String,
  placeholder~ : String = "",
  style~ : Style = Style::default(),
) -> Node[Msg] {
  Node::new(
    NodeId::new(id),
    Input(value~, placeholder~),
    style~,
    focusable=true,
  )
}

///|
pub fn[Msg] textarea(
  id : String,
  value : String,
  rows~ : Int32 = 4,
  style~ : Style = Style::default(),
) -> Node[Msg] {
  Node::new(NodeId::new(id), TextArea(value~, rows~), style~, focusable=true)
}

///|
pub fn[Msg] checkbox(
  id : String,
  label : String,
  checked~ : Bool = false,
  style~ : Style = Style::default(),
) -> Node[Msg] {
  Node::new(NodeId::new(id), Checkbox(label~, checked~), style~, focusable=true)
}

///|
pub fn[Msg] radio(
  id : String,
  label : String,
  selected~ : Bool = false,
  style~ : Style = Style::default(),
) -> Node[Msg] {
  Node::new(NodeId::new(id), Radio(label~, selected~), style~, focusable=true)
}

///|
pub fn[Msg] switch_(
  id : String,
  checked~ : Bool = false,
  style~ : Style = Style::default(),
) -> Node[Msg] {
  Node::new(NodeId::new(id), Switch(checked~), style~, focusable=true)
}

///|
pub fn[Msg] slider(
  id : String,
  value : Double,
  low~ : Double = 0.0,
  high~ : Double = 1.0,
  style~ : Style = Style::default(),
) -> Node[Msg] {
  Node::new(
    NodeId::new(id),
    Slider(value~, low~, high~),
    style~,
    focusable=true,
  )
}

///|
pub fn[Msg] select_(
  id : String,
  items : Array[String],
  selected~ : Int32 = 0,
  style~ : Style = Style::default(),
) -> Node[Msg] {
  Node::new(NodeId::new(id), Select(items~, selected~), style~, focusable=true)
}

///|
pub fn[Msg] list_(
  id : String,
  items : Array[String],
  selected~ : Int32 = -1,
  style~ : Style = Style::default(),
) -> Node[Msg] {
  Node::new(NodeId::new(id), List(items~, selected~), style~, focusable=true)
}

///|
pub fn[Msg] table(
  id : String,
  headers : Array[String],
  rows : Array[Array[String]],
  selected~ : Int32 = -1,
  style~ : Style = Style::default(),
) -> Node[Msg] {
  Node::new(
    NodeId::new(id),
    Table(headers~, rows~, selected~),
    style~,
    focusable=true,
  )
}

///|
pub fn[Msg] progress(
  id : String,
  fraction : Double,
  label~ : String = "",
  style~ : Style = Style::default(),
) -> Node[Msg] {
  Node::new(NodeId::new(id), Progress(fraction~, label~), style~)
}

///|
pub fn[Msg] spinner(
  id : String,
  phase~ : Double = 0.0,
  label~ : String = "",
  style~ : Style = Style::default(),
) -> Node[Msg] {
  Node::new(NodeId::new(id), Spinner(phase~, label~), style~)
}

///|
pub fn[Msg] badge(
  id : String,
  label : String,
  style~ : Style = Style::default(),
) -> Node[Msg] {
  Node::new(NodeId::new(id), Badge(label), style~)
}

///|
pub fn[Msg] link(
  id : String,
  label : String,
  href~ : String = "",
  style~ : Style = Style::default(),
) -> Node[Msg] {
  Node::new(NodeId::new(id), Link(label~, href~), style~, focusable=true)
}

///|
pub fn[Msg] image(
  id : String,
  image_id : String,
  style~ : Style = Style::default(),
) -> Node[Msg] {
  Node::new(NodeId::new(id), Image(id=image_id), style~)
}

///|
pub fn[Msg] color_picker(
  id : String,
  color : String,
  style~ : Style = Style::default(),
) -> Node[Msg] {
  Node::new(NodeId::new(id), ColorPicker(color~), style~, focusable=true)
}

///|
pub fn[Msg] separator(id : String) -> Node[Msg] {
  Node::new(NodeId::new(id), Separator)
}

///|
pub fn[Msg] spacer(
  id : String,
  width~ : Double = 0.0,
  height~ : Double = 8.0,
) -> Node[Msg] {
  Node::new(NodeId::new(id), Spacer(width~, height~))
}

///|
pub fn[Msg] canvas(
  id : String,
  slot_id : String,
  style~ : Style = Style::default(),
) -> Node[Msg] {
  Node::new(NodeId::new(id), CanvasSlot(id=slot_id), style~)
}

///|
pub fn[Msg] slot3d(
  id : String,
  scene_tag~ : String = "",
  style~ : Style = Style::default(),
) -> Node[Msg] {
  Node::new(NodeId::new(id), Pass3DSlot(id~, scene_tag~), style~)
}

///|
/// Embed an open third-party `Widget` implementation into the unified UI tree.
pub fn[Msg] custom(
  id : String,
  widget : &Widget,
  style~ : Style = Style::default(),
  focusable~ : Bool = false,
) -> Node[Msg] {
  Node::new(NodeId::new(id), Custom(widget), style~, focusable~)
}
