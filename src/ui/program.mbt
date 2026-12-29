///|
/// Full Elm Architecture program with `Cmd[Msg]` and `Sub[Msg]`, bridging cleanly
/// onto `@spec.App`.
pub struct Program[Model, Msg] {
  mut model : Model
  update : (Model, Msg) -> (Model, Cmd[Msg])
  view : (Model) -> Node[Msg]
  subscriptions : (Model) -> Sub[Msg]
  engine : &LayoutEngine
  theme : Theme
  keymap : KeyMap[Msg]
  mut pending_host_cmds : Array[@spec.HostCmd]
  mut last_boxes : Array[HitBox]
  focus_ring : FocusRing
}

///|
pub fn[Model, Msg] Program::new(
  init : (Model, Cmd[Msg]),
  update : (Model, Msg) -> (Model, Cmd[Msg]),
  view : (Model) -> Node[Msg],
  subscriptions~ : (Model) -> Sub[Msg] = fn(_) { Sub::none() },
  engine~ : &LayoutEngine,
  keymap~ : KeyMap[Msg] = KeyMap::new(),
  theme~ : Theme = Theme::default(),
) -> Program[Model, Msg] {
  let p : Program[Model, Msg] = {
    model: init.0,
    update,
    view,
    subscriptions,
    engine,
    theme,
    keymap,
    pending_host_cmds: [],
    last_boxes: [],
    focus_ring: FocusRing::new(),
  }
  p.run_cmd(init.1)
  p
}

///|
pub fn[Model, Msg] Program::model(self : Program[Model, Msg]) -> Model {
  self.model
}

///|
pub fn[Model, Msg] Program::active_subs(self : Program[Model, Msg]) -> Sub[Msg] {
  (self.subscriptions)(self.model)
}

///|
pub fn[Model, Msg] Program::drain_host_cmds(
  self : Program[Model, Msg],
) -> Array[@spec.HostCmd] {
  let out = self.pending_host_cmds
  self.pending_host_cmds = []
  out
}

///|
fn[Model, Msg] Program::run_cmd(
  self : Program[Model, Msg],
  cmd : Cmd[Msg],
) -> Unit {
  for h in cmd.to_host_cmds() {
    self.pending_host_cmds.push(h)
  }
  for m in cmd.to_messages() {
    let (next_model, next_cmd) = (self.update)(self.model, m)
    self.model = next_model
    self.run_cmd(next_cmd)
  }
}

///|
pub impl[Model, Msg] @spec.App for Program[Model, Msg] with fn step(self, raw) {
  let sub = (self.subscriptions)(self.model)
  for ev in raw.events {
    let msgs : Array[Msg] = []
    fire_sub(sub, ev, raw.dt, msgs)
    for m in msgs {
      let (nm, nc) = (self.update)(self.model, m)
      self.model = nm
      self.run_cmd(nc)
    }
    match ev {
      @spec.Pointer(kind=@spec.Down, x~, y~, ..) =>
        match hit_test(self.last_boxes, x, y) {
          Some(hit) => {
            let tree = (self.view)(self.model)
            let path : Array[(NodeId, Array[Listener[Msg]])] = []
            if find_path_into(tree, hit.id, path) {
              let res = dispatch_path(path, Click(hit.id))
              for m in res.messages {
                let (nm, nc) = (self.update)(self.model, m)
                self.model = nm
                self.run_cmd(nc)
              }
            }
          }
          None => ()
        }
      _ => ()
    }
  }
  let tree = (self.view)(self.model)
  let ids : Array[NodeId] = []
  collect_focusable(tree, ids)
  self.focus_ring.set_order(ids)
  let pal = self.theme.resolve()
  let (frame, boxes) = self.engine.render(
    tree.to_render(),
    raw.viewport,
    pal,
    self.focus_ring.current(),
    None,
  )
  self.last_boxes = boxes
  if self.pending_host_cmds.is_empty() {
    frame
  } else {
    let cmds = frame.host_cmds.copy()
    for h in self.drain_host_cmds() {
      cmds.push(h)
    }
    { ..frame, host_cmds: cmds, }
  }
}
