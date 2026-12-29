///|
/// Layout container and embedding slot constructors for `Node[Msg]`.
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
