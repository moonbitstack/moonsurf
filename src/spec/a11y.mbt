// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// Standard accessibility action supported by a node.
#derive(Eq, Debug)
pub(all) enum A11yAction {
  Focus
  Click
  SetValue
  Toggle
  Increment
  Decrement
  ScrollIntoView
  Expand
  Collapse
}

///|
/// Accessibility state flags of a node.
#derive(Eq, Debug)
pub(all) struct A11yState {
  focused : Bool
  disabled : Bool
  checked : Bool?
  expanded : Bool?
  live_polite : Bool
}

///|
/// Flattened accessibility tree node with explicit parent and child links.
#derive(Eq, Debug)
pub(all) struct A11yNode {
  id : String
  parent : String?
  role : String
  name : String
  value : String
  bounds : @moonmath.Rect
  state : A11yState
  actions : Array[A11yAction]
  children : Array[String]
}

///|
/// Accessibility tree snapshot extracted from a `Frame`.
#derive(Eq, Debug)
pub(all) struct A11yTree {
  root_id : String
  focus_id : String?
  announcements : Array[String]
  nodes : Array[A11yNode]
}

///|
/// Map a semantic `Role` to a WAI-ARIA role string.
pub fn a11y_role_name(role : Role) -> String {
  match role {
    Container => "generic"
    Row => "group"
    Column => "group"
    Grid => "grid"
    Panel => "region"
    Scroll => "region"
    Tabs => "tablist"
    Modal => "dialog"
    Split => "group"
    Heading(_) => "heading"
    Text => "text"
    Button => "button"
    TextInput => "textbox"
    TextArea => "textbox"
    Checkbox => "checkbox"
    Radio => "radio"
    Switch => "switch"
    Slider => "slider"
    Select => "combobox"
    List => "list"
    ListItem => "listitem"
    Table => "table"
    Progress => "progressbar"
    Spinner => "status"
    Badge => "status"
    Separator => "separator"
    Link => "link"
    Image => "img"
    ColorPicker => "textbox"
    CanvasSlot => "img"
    Custom(name) => "custom:" + name
  }
}

///|
fn infer_a11y_actions(role : Role, disabled : Bool) -> Array[A11yAction] {
  if disabled {
    return []
  }
  match role {
    Button | Link => [Focus, Click]
    TextInput | TextArea | ColorPicker => [Focus, SetValue]
    Checkbox | Radio | Switch => [Focus, Toggle]
    Slider => [Focus, Increment, Decrement]
    Select | Tabs => [Focus, Expand, Collapse]
    Scroll => [ScrollIntoView]
    ListItem => [Focus, Click, ScrollIntoView]
    Custom(_) => [Focus, Click]
    _ => []
  }
}

///|
fn role_checked_state(role : Role, checked : Bool) -> Bool? {
  match role {
    Checkbox | Radio | Switch => Some(checked)
    _ => None
  }
}

///|
fn collect_a11y_node(
  sem : SemanticNode,
  parent : String?,
  nodes : Array[A11yNode],
  focus_id : Ref[String?],
) -> Unit {
  if sem.focused && focus_id.val is None {
    focus_id.val = Some(sem.id)
  }
  let child_ids = sem.children.map(fn(c) { c.id })
  let live_polite = match sem.role {
    Spinner | Badge => true
    _ => false
  }
  nodes.push({
    id: sem.id,
    parent,
    role: a11y_role_name(sem.role),
    name: sem.label,
    value: sem.value,
    bounds: sem.bounds,
    state: {
      focused: sem.focused,
      disabled: sem.disabled,
      checked: role_checked_state(sem.role, sem.checked),
      expanded: None,
      live_polite,
    },
    actions: infer_a11y_actions(sem.role, sem.disabled),
    children: child_ids,
  })
  for child in sem.children {
    collect_a11y_node(child, Some(sem.id), nodes, focus_id)
  }
}

///|
/// Build an `A11yTree` snapshot from a rendered `Frame`.
pub fn A11yTree::from_frame(frame : Frame) -> A11yTree {
  let root_id = "__root__"
  let nodes : Array[A11yNode] = []
  let focus_id : Ref[String?] = { val: None, }
  let top_children = frame.semantic.map(fn(n) { n.id })
  let root_bounds = @moonmath.Rect::new(
    @moonmath.Vec2::new(0.0, 0.0),
    @moonmath.Vec2::new(
      Float::from_double(frame.viewport.width),
      Float::from_double(frame.viewport.height),
    ),
  )
  nodes.push({
    id: root_id,
    parent: None,
    role: "window",
    name: frame.title.unwrap_or(""),
    value: "",
    bounds: root_bounds,
    state: {
      focused: frame.viewport.focused,
      disabled: false,
      checked: None,
      expanded: None,
      live_polite: false,
    },
    actions: [],
    children: top_children,
  })
  for node in frame.semantic {
    collect_a11y_node(node, Some(root_id), nodes, focus_id)
  }
  let announcements : Array[String] = []
  for cmd in frame.host_cmds {
    match cmd {
      Announce(msg) => announcements.push(msg)
      _ => ()
    }
  }
  { root_id, focus_id: focus_id.val, announcements, nodes, }
}

///|
/// Look up an accessibility node by `id`.
pub fn A11yTree::find(self : A11yTree, id : String) -> A11yNode? {
  for node in self.nodes {
    if node.id == id {
      return Some(node)
    }
  }
  None
}

///|
fn a11y_action_name(action : A11yAction) -> String {
  match action {
    Focus => "focus"
    Click => "click"
    SetValue => "set_value"
    Toggle => "toggle"
    Increment => "increment"
    Decrement => "decrement"
    ScrollIntoView => "scroll_into_view"
    Expand => "expand"
    Collapse => "collapse"
  }
}

///|
fn json_escape_into(buf : StringBuilder, s : String) -> Unit {
  buf.write_char('"')
  for ch in s {
    match ch {
      '"' => buf.write_string("\\\"")
      '\\' => buf.write_string("\\\\")
      '\n' => buf.write_string("\\n")
      '\r' => buf.write_string("\\r")
      '\t' => buf.write_string("\\t")
      _ => buf.write_char(ch)
    }
  }
  buf.write_char('"')
}

///|
fn write_opt_str(buf : StringBuilder, val : String?) -> Unit {
  match val {
    Some(s) => json_escape_into(buf, s)
    None => buf.write_string("null")
  }
}

///|
fn write_opt_bool(buf : StringBuilder, val : Bool?) -> Unit {
  match val {
    Some(true) => buf.write_string("true")
    Some(false) => buf.write_string("false")
    None => buf.write_string("null")
  }
}

///|
/// Serialize the accessibility tree to deterministic canonical JSON.
pub fn A11yTree::to_json_string(self : A11yTree) -> String {
  let buf = StringBuilder()
  buf.write_string("{\"root_id\":")
  json_escape_into(buf, self.root_id)
  buf.write_string(",\"focus_id\":")
  write_opt_str(buf, self.focus_id)
  buf.write_string(",\"announcements\":[")
  for i = 0; i < self.announcements.length(); i = i + 1 {
    if i > 0 {
      buf.write_char(',')
    }
    json_escape_into(buf, self.announcements[i])
  }
  buf.write_string("],\"nodes\":[")
  for i = 0; i < self.nodes.length(); i = i + 1 {
    if i > 0 {
      buf.write_char(',')
    }
    let n = self.nodes[i]
    buf.write_string("{\"id\":")
    json_escape_into(buf, n.id)
    buf.write_string(",\"parent\":")
    write_opt_str(buf, n.parent)
    buf.write_string(",\"role\":")
    json_escape_into(buf, n.role)
    buf.write_string(",\"name\":")
    json_escape_into(buf, n.name)
    buf.write_string(",\"value\":")
    json_escape_into(buf, n.value)
    buf.write_string(",\"bounds\":{\"x\":")
    buf.write_string(n.bounds.origin.x.to_string())
    buf.write_string(",\"y\":")
    buf.write_string(n.bounds.origin.y.to_string())
    buf.write_string(",\"w\":")
    buf.write_string(n.bounds.size.x.to_string())
    buf.write_string(",\"h\":")
    buf.write_string(n.bounds.size.y.to_string())
    buf.write_string("},\"state\":{\"focused\":")
    buf.write_string(n.state.focused.to_string())
    buf.write_string(",\"disabled\":")
    buf.write_string(n.state.disabled.to_string())
    buf.write_string(",\"checked\":")
    write_opt_bool(buf, n.state.checked)
    buf.write_string(",\"expanded\":")
    write_opt_bool(buf, n.state.expanded)
    buf.write_string(",\"live_polite\":")
    buf.write_string(n.state.live_polite.to_string())
    buf.write_string("},\"actions\":[")
    for j = 0; j < n.actions.length(); j = j + 1 {
      if j > 0 {
        buf.write_char(',')
      }
      json_escape_into(buf, a11y_action_name(n.actions[j]))
    }
    buf.write_string("],\"children\":[")
    for j = 0; j < n.children.length(); j = j + 1 {
      if j > 0 {
        buf.write_char(',')
      }
      json_escape_into(buf, n.children[j])
    }
    buf.write_string("]}")
  }
  buf.write_string("]}")
  buf.to_string()
}
