///|
/// Spatial hit-test record emitted by a `LayoutEngine` in paint order.
#derive(Eq, Debug)
pub(all) struct HitBox {
  id : NodeId
  bounds : @moonmath.Rect
  focusable : Bool
  disabled : Bool
}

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
fn[Msg] find_path_into(
  node : Node[Msg],
  target : NodeId,
  acc : Array[(NodeId, Array[Listener[Msg]])],
) -> Bool {
  acc.push((node.id, node.listeners))
  if node.id == target {
    return true
  }
  for child in node.children {
    if find_path_into(child, target, acc) {
      return true
    }
  }
  ignore(acc.pop())
  false
}

///|
fn[Msg] find_node(node : Node[Msg], target : NodeId) -> Node[Msg]? {
  if node.id == target {
    return Some(node)
  }
  for child in node.children {
    match find_node(child, target) {
      Some(found) => return Some(found)
      None => ()
    }
  }
  None
}

///|
fn[Msg] collect_focusable(node : Node[Msg], out : Array[NodeId]) -> Unit {
  if node.focusable && !node.disabled {
    out.push(node.id)
  }
  for child in node.children {
    collect_focusable(child, out)
  }
}

///|
fn hit_test(boxes : Array[HitBox], x : Double, y : Double) -> HitBox? {
  let pt = @moonmath.Vec2::new(Float::from_double(x), Float::from_double(y))
  let mut i = boxes.length() - 1
  while i >= 0 {
    let b = boxes[i]
    if b.bounds.contains(pt) {
      return Some(b)
    }
    i = i - 1
  }
  None
}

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
            let next_idx = (active + 1) % labels.length()
            ignore(
              self.dispatch_to(tree, target, Select(id=target, index=next_idx)),
            )
          }
        Select(items~, selected~) =>
          if !items.is_empty() {
            let next_idx = (selected + 1) % items.length()
            ignore(
              self.dispatch_to(tree, target, Select(id=target, index=next_idx)),
            )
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
        let mut handled_by_keymap = false
        match self.keymap.match_key(key, mods, focused_path~) {
          Some(msg) => {
            self.model = (self.update)(self.model, msg)
            handled_by_keymap = true
          }
          None => ()
        }
        if !handled_by_keymap {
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
                Some(fid) => {
                  let prevented = self.dispatch_to(
                    tree,
                    fid,
                    KeyDown(key~, mods~, repeat~),
                  )
                  if !prevented {
                    match (key, find_node(tree, fid)) {
                      (@spec.Enter, Some(node)) =>
                        match node.kind {
                          Input(value~, ..) | TextArea(value~, ..) =>
                            ignore(
                              self.dispatch_to(
                                tree,
                                fid,
                                Submit(id=fid, text=value),
                              ),
                            )
                          _ => self.synthesize_activation(tree, fid)
                        }
                      (@spec.Space, Some(node)) =>
                        match node.kind {
                          Input(..) | TextArea(..) => ()
                          _ => self.synthesize_activation(tree, fid)
                        }
                      (@spec.Backspace, Some(node)) =>
                        match node.kind {
                          Input(value~, ..) | TextArea(value~, ..) =>
                            if value.length() > 0 {
                              let next_val = value[0:value.length() - 1].to_owned()
                              ignore(
                                self.dispatch_to(
                                  tree,
                                  fid,
                                  Change(id=fid, text=next_val),
                                ),
                              )
                            }
                          _ => ()
                        }
                      (@spec.Right, Some(node)) =>
                        match node.kind {
                          Slider(value~, low~, high~) => {
                            let step = (high - low) * 0.1
                            let next = if value + step > high {
                              high
                            } else {
                              value + step
                            }
                            ignore(
                              self.dispatch_to(
                                tree,
                                fid,
                                Slide(id=fid, value=next),
                              ),
                            )
                          }
                          _ => ()
                        }
                      (@spec.Left, Some(node)) =>
                        match node.kind {
                          Slider(value~, low~, high~) => {
                            let step = (high - low) * 0.1
                            let next = if value - step < low {
                              low
                            } else {
                              value - step
                            }
                            ignore(
                              self.dispatch_to(
                                tree,
                                fid,
                                Slide(id=fid, value=next),
                              ),
                            )
                          }
                          _ => ()
                        }
                      _ => ()
                    }
                  }
                }
                None => ()
              }
          }
        }
      }
      @spec.KeyUp(key~, mods~) =>
        match self.focus_ring.current() {
          Some(fid) => ignore(self.dispatch_to(tree, fid, KeyUp(key~, mods~)))
          None => ()
        }
      @spec.Text(s) =>
        match self.focus_ring.current() {
          Some(fid) => {
            let prevented = self.dispatch_to(tree, fid, Text(s))
            if !prevented {
              match find_node(tree, fid) {
                Some(node) =>
                  match node.kind {
                    Input(value~, ..) | TextArea(value~, ..) =>
                      ignore(
                        self.dispatch_to(
                          tree,
                          fid,
                          Change(id=fid, text=value + s),
                        ),
                      )
                    _ => ()
                  }
                None => ()
              }
            }
          }
          None => ()
        }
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
      @spec.ImeCommit(s) =>
        match self.focus_ring.current() {
          Some(fid) => {
            let prevented = self.dispatch_to(tree, fid, ImeCommit(s))
            if !prevented {
              match find_node(tree, fid) {
                Some(node) =>
                  match node.kind {
                    Input(value~, ..) | TextArea(value~, ..) =>
                      ignore(
                        self.dispatch_to(
                          tree,
                          fid,
                          Change(id=fid, text=value + s),
                        ),
                      )
                    _ => ()
                  }
                None => ()
              }
            }
          }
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
    // Refresh view tree after each event so subsequent events see latest state.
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
