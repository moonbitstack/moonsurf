///|
/// Atomic interactive and display control constructors for `Node[Msg]`.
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
