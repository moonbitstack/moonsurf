///|
/// Unified TEA runtime binding a `Model`, `update`, `view`, `KeyMap`, `Theme`,
/// and any `LayoutEngine` to `@spec.App`.
pub struct Runtime[Model, Msg] {
  mut model : Model
  update : (Model, Msg) -> Model
  view : (Model) -> Node[Msg]
  keymap : KeyMap[Msg]
  mut theme : Theme
  engine : &LayoutEngine
  focus_ring : FocusRing
  mut hovered : NodeId?
  mut last_boxes : Array[HitBox]
  mut system_dark : Bool
  mut local_hour : Int32
}

///|
pub fn[Model, Msg] Runtime::new(
  init : Model,
  update : (Model, Msg) -> Model,
  view : (Model) -> Node[Msg],
  engine~ : &LayoutEngine,
  keymap~ : KeyMap[Msg] = KeyMap::new(),
  theme~ : Theme = Theme::default(),
) -> Runtime[Model, Msg] {
  {
    model: init,
    update,
    view,
    keymap,
    theme,
    engine,
    focus_ring: FocusRing::new(),
    hovered: None,
    last_boxes: [],
    system_dark: false,
    local_hour: 12,
  }
}

///|
pub fn[Model, Msg] Runtime::model(self : Runtime[Model, Msg]) -> Model {
  self.model
}

///|
pub fn[Model, Msg] Runtime::focused(self : Runtime[Model, Msg]) -> NodeId? {
  self.focus_ring.current()
}

///|
pub fn[Model, Msg] Runtime::set_theme_mode(
  self : Runtime[Model, Msg],
  mode : @spec.ThemeMode,
) -> Unit {
  self.theme = { ..self.theme, mode, }
}

///|
pub fn[Model, Msg] Runtime::set_clock_hour(
  self : Runtime[Model, Msg],
  hour : Int32,
) -> Unit {
  self.local_hour = hour
}

///|
fn[Model, Msg] Runtime::apply_messages(
  self : Runtime[Model, Msg],
  msgs : Array[Msg],
) -> Unit {
  for msg in msgs {
    self.model = (self.update)(self.model, msg)
  }
}

///|
fn[Model, Msg] Runtime::dispatch_to(
  self : Runtime[Model, Msg],
  tree : Node[Msg],
  target : NodeId,
  event : UiEvent,
) -> Bool {
  let path : Array[(NodeId, Array[Listener[Msg]])] = []
  if !find_path_into(tree, target, path) {
    return false
  }
  let res = dispatch_path(path, event)
  self.apply_messages(res.messages)
  res.default_prevented
}

///|
fn[Model, Msg] Runtime::set_focus(
  self : Runtime[Model, Msg],
  tree : Node[Msg],
  target : NodeId,
) -> Unit {
  let (blurred, focused) = self.focus_ring.focus(target)
  match blurred {
    Some(prev) => ignore(self.dispatch_to(tree, prev, Blur(prev)))
    None => ()
  }
  match focused {
    Some(cur) => ignore(self.dispatch_to(tree, cur, Focus(cur)))
    None => ()
  }
}

///|
fn[Model, Msg] Runtime::synthesize_activation(
  self : Runtime[Model, Msg],
  tree : Node[Msg],
  target : NodeId,
) -> Unit {
  match find_node(tree, target) {
    None => ()
    Some(node) => {
      if node.disabled {
        return
      }
      match node.kind {
        Button(_) | Link(_) | Custom(_) =>
          ignore(self.dispatch_to(tree, target, Click(target)))
        Checkbox(checked~, ..) | Switch(checked~) =>
          ignore(
            self.dispatch_to(tree, target, Toggle(id=target, checked=!checked)),
          )
        Radio(..) =>
          ignore(
            self.dispatch_to(tree, target, Toggle(id=target, checked=true)),
          )
        Tabs(labels~, active~) =>
          if !labels.is_empty() {
            let nxt = (active + 1) % labels.length()
            ignore(self.dispatch_to(tree, target, Select(id=target, index=nxt)))
          }
        Select(items~, selected~) =>
          if !items.is_empty() {
            let nxt = (selected + 1) % items.length()
            ignore(self.dispatch_to(tree, target, Select(id=target, index=nxt)))
          }
        _ => ()
      }
    }
  }
}

///|
pub impl[Model, Msg] @spec.App for Runtime[Model, Msg] with fn step(self, raw) {
  let mut tree = (self.view)(self.model)
  let focus_ids : Array[NodeId] = []
  collect_focusable(tree, focus_ids)
  self.focus_ring.set_order(focus_ids)
  if self.last_boxes.is_empty() {
    let pal = self.theme.resolve(
      system_dark=self.system_dark,
      hour=self.local_hour,
    )
    let (_f, boxes) = self.engine.render(
      tree.to_render(),
      raw.viewport,
      pal,
      self.focus_ring.current(),
      self.hovered,
    )
    self.last_boxes = boxes
  }
  for ev in raw.events {
    self.handle_event(tree, ev, raw.now * 1000.0)
    tree = (self.view)(self.model)
    let next_ids : Array[NodeId] = []
    collect_focusable(tree, next_ids)
    self.focus_ring.set_order(next_ids)
  }
  let palette = self.theme.resolve(
    system_dark=self.system_dark,
    hour=self.local_hour,
  )
  let (frame, boxes) = self.engine.render(
    tree.to_render(),
    raw.viewport,
    palette,
    self.focus_ring.current(),
    self.hovered,
  )
  self.last_boxes = boxes
  frame
}

///|
fn[Model, Msg] Runtime::handle_event(
  self : Runtime[Model, Msg],
  tree : Node[Msg],
  ev : @spec.Event,
  now_ms : Double,
) -> Unit {
  match ev {
    @spec.ThemeChanged(mode) =>
      match mode {
        @spec.Dark => self.system_dark = true
        @spec.Light => self.system_dark = false
        _ => self.theme = { ..self.theme, mode, }
      }
    @spec.Pointer(kind~, x~, y~, button~, mods~) =>
      match hit_test(self.last_boxes, x, y) {
        Some(hit) => {
          if kind == @spec.Move && self.hovered != Some(hit.id) {
            match self.hovered {
              Some(prev) =>
                ignore(
                  self.dispatch_to(tree, prev, Hover(id=prev, entered=false)),
                )
              None => ()
            }
            self.hovered = Some(hit.id)
            ignore(
              self.dispatch_to(tree, hit.id, Hover(id=hit.id, entered=true)),
            )
          }
          let prevented = self.dispatch_to(
            tree,
            hit.id,
            Pointer(kind~, x~, y~, button~, mods~),
          )
          if !prevented && kind == @spec.Down && !hit.disabled {
            if hit.focusable {
              self.set_focus(tree, hit.id)
            }
            self.synthesize_activation(tree, hit.id)
          }
        }
        None =>
          if kind == @spec.Down {
            match self.focus_ring.blur() {
              Some(prev) => ignore(self.dispatch_to(tree, prev, Blur(prev)))
              None => ()
            }
          }
      }
    @spec.Wheel(dx~, dy~, x~, y~, ..) =>
      match hit_test(self.last_boxes, x, y) {
        Some(hit) =>
          ignore(self.dispatch_to(tree, hit.id, Scroll(dx~, dy~, x~, y~)))
        None => ()
      }
    @spec.KeyDown(key~, mods~, repeat~) => {
      let focused_path : Array[NodeId] = []
      match self.focus_ring.current() {
        Some(fid) => {
          let p : Array[(NodeId, Array[Listener[Msg]])] = []
          if find_path_into(tree, fid, p) {
            for item in p {
              focused_path.push(item.0)
            }
          }
        }
        None => ()
      }
      match self.keymap.match_key(key, mods, focused_path~, now_ms~) {
        Some(msg) => {
          self.model = (self.update)(self.model, msg)
          return
        }
        None => ()
      }
      match key {
        @spec.Tab => {
          let (blurred, focused) = if mods.shift {
            self.focus_ring.prev()
          } else {
            self.focus_ring.next()
          }
          match blurred {
            Some(prev) => ignore(self.dispatch_to(tree, prev, Blur(prev)))
            None => ()
          }
          match focused {
            Some(cur) => ignore(self.dispatch_to(tree, cur, Focus(cur)))
            None => ()
          }
        }
        _ =>
          match self.focus_ring.current() {
            Some(fid) =>
              if !self.dispatch_to(tree, fid, KeyDown(key~, mods~, repeat~)) {
                self.default_key_action(tree, fid, key)
              }
            None => ()
          }
      }
    }
    @spec.KeyUp(key~, mods~) =>
      match self.focus_ring.current() {
        Some(fid) => ignore(self.dispatch_to(tree, fid, KeyUp(key~, mods~)))
        None => ()
      }
    @spec.Text(s) => self.handle_text_input(tree, s, false)
    @spec.ImeCommit(s) => self.handle_text_input(tree, s, true)
    @spec.ImePreedit(text~, cursor_start~, cursor_end~) =>
      match self.focus_ring.current() {
        Some(fid) =>
          ignore(
            self.dispatch_to(
              tree,
              fid,
              ImePreedit(text~, cursor_start~, cursor_end~),
            ),
          )
        None => ()
      }
    @spec.FileDrop(paths~, x~, y~) =>
      match hit_test(self.last_boxes, x, y) {
        Some(hit) =>
          ignore(self.dispatch_to(tree, hit.id, FileDrop(paths~, x~, y~)))
        None => ()
      }
    @spec.Touch(kind~, x~, y~, mods~, ..) =>
      match hit_test(self.last_boxes, x, y) {
        Some(hit) => {
          let prevented = self.dispatch_to(
            tree,
            hit.id,
            Pointer(kind~, x~, y~, button=Some(@spec.Primary), mods~),
          )
          if !prevented && kind == @spec.Down && !hit.disabled {
            if hit.focusable {
              self.set_focus(tree, hit.id)
            }
            self.synthesize_activation(tree, hit.id)
          }
        }
        None => ()
      }
    _ => ()
  }
}

///|
fn[Model, Msg] Runtime::handle_text_input(
  self : Runtime[Model, Msg],
  tree : Node[Msg],
  s : String,
  is_ime : Bool,
) -> Unit {
  match self.focus_ring.current() {
    Some(fid) => {
      let ev : UiEvent = if is_ime {
        UiEvent::ImeCommit(s)
      } else {
        UiEvent::Text(s)
      }
      if !self.dispatch_to(tree, fid, ev) {
        match find_node(tree, fid) {
          Some(node) =>
            match node.kind {
              Input(value~, ..) | TextArea(value~, ..) =>
                ignore(
                  self.dispatch_to(tree, fid, Change(id=fid, text=value + s)),
                )
              _ => ()
            }
          None => ()
        }
      }
    }
    None => ()
  }
}
