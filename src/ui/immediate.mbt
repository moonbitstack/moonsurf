///|
/// Lightweight immediate-mode builder compiling directly into a unified `Node[Msg]`
/// tree with identical event listeners and styling.
pub struct Ui[Msg] {
  id : String
  priv children : Array[Node[Msg]]
}

///|
pub fn[Msg] Ui::new(id~ : String = "root") -> Ui[Msg] {
  { id, children: [], }
}

///|
pub fn[Msg] Ui::add(self : Ui[Msg], node : Node[Msg]) -> Unit {
  self.children.push(node)
}

///|
pub fn[Msg] Ui::heading(self : Ui[Msg], id : String, content : String) -> Unit {
  self.children.push(heading(id, content))
}

///|
pub fn[Msg] Ui::text(self : Ui[Msg], id : String, content : String) -> Unit {
  self.children.push(text(id, content))
}

///|
pub fn[Msg] Ui::button(
  self : Ui[Msg],
  id : String,
  label : String,
  on_click_msg : Msg,
) -> Unit {
  self.children.push(button(id, label).on_click_msg(on_click_msg))
}

///|
pub fn[Msg] Ui::checkbox(
  self : Ui[Msg],
  id : String,
  label : String,
  checked : Bool,
  on_toggle : (Bool) -> Msg,
) -> Unit {
  self.children.push(checkbox(id, label, checked~).on_toggle(on_toggle))
}

///|
pub fn[Msg] Ui::switch_(
  self : Ui[Msg],
  id : String,
  checked : Bool,
  on_toggle : (Bool) -> Msg,
) -> Unit {
  self.children.push(switch_(id, checked~).on_toggle(on_toggle))
}

///|
pub fn[Msg] Ui::input(
  self : Ui[Msg],
  id : String,
  value : String,
  on_change : (String) -> Msg,
  placeholder~ : String = "",
) -> Unit {
  self.children.push(input(id, value, placeholder~).on_change(on_change))
}

///|
pub fn[Msg] Ui::slider(
  self : Ui[Msg],
  id : String,
  value : Double,
  on_slide : (Double) -> Msg,
  low~ : Double = 0.0,
  high~ : Double = 1.0,
) -> Unit {
  self.children.push(slider(id, value, low~, high~).on_slide(on_slide))
}

///|
pub fn[Msg] Ui::progress(
  self : Ui[Msg],
  id : String,
  fraction : Double,
  label~ : String = "",
) -> Unit {
  self.children.push(progress(id, fraction, label~))
}

///|
pub fn[Msg] Ui::badge(self : Ui[Msg], id : String, label : String) -> Unit {
  self.children.push(badge(id, label))
}

///|
pub fn[Msg] Ui::separator(self : Ui[Msg], id : String) -> Unit {
  self.children.push(separator(id))
}

///|
pub fn[Msg] Ui::row(
  self : Ui[Msg],
  id : String,
  build : (Ui[Msg]) -> Unit,
) -> Unit {
  let sub : Ui[Msg] = Ui::new(id~)
  build(sub)
  self.children.push(row(id, sub.children))
}

///|
pub fn[Msg] Ui::col(
  self : Ui[Msg],
  id : String,
  build : (Ui[Msg]) -> Unit,
) -> Unit {
  let sub : Ui[Msg] = Ui::new(id~)
  build(sub)
  self.children.push(col(id, sub.children))
}

///|
pub fn[Msg] Ui::panel(
  self : Ui[Msg],
  id : String,
  title : String,
  build : (Ui[Msg]) -> Unit,
) -> Unit {
  let sub : Ui[Msg] = Ui::new(id~)
  build(sub)
  self.children.push(panel(id, title, sub.children))
}

///|
pub fn[Msg] Ui::custom(
  self : Ui[Msg],
  id : String,
  widget : &Widget,
  style~ : Style = Style::default(),
  focusable~ : Bool = false,
) -> Unit {
  self.children.push(custom(id, widget, style~, focusable~))
}

///|
pub fn[Msg] Ui::finish(self : Ui[Msg]) -> Node[Msg] {
  col(self.id, self.children)
}
