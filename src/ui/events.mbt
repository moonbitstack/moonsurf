///|
#derive(Eq, Debug)
pub(all) enum Phase {
  Capture
  Target
  Bubble
}

///|
#derive(Eq, Debug)
pub(all) enum EventKind {
  Click
  Toggle
  Change
  Submit
  Select
  Slide
  KeyDown
  KeyUp
  Text
  Pointer
  Scroll
  Focus
  Blur
  Hover
  ImePreedit
  ImeCommit
  FileDrop
}

///|
/// Mutable propagation & default-action context passed to every listener.
pub struct EventCtx {
  phase : Phase
  target : NodeId
  current : NodeId
  priv mut stopped : Bool
  priv mut prevented : Bool
}

///|
pub fn EventCtx::new(
  phase : Phase,
  target : NodeId,
  current : NodeId,
) -> EventCtx {
  { phase, target, current, stopped: false, prevented: false, }
}

///|
pub fn EventCtx::stop_propagation(self : EventCtx) -> Unit {
  self.stopped = true
}

///|
pub fn EventCtx::prevent_default(self : EventCtx) -> Unit {
  self.prevented = true
}

///|
pub fn EventCtx::is_stopped(self : EventCtx) -> Bool {
  self.stopped
}

///|
pub fn EventCtx::is_default_prevented(self : EventCtx) -> Bool {
  self.prevented
}

///|
/// Unified high-level + raw UI event payload.
#derive(Eq, Debug)
pub(all) enum UiEvent {
  Click(NodeId)
  Toggle(id~ : NodeId, checked~ : Bool)
  Change(id~ : NodeId, text~ : String)
  Submit(id~ : NodeId, text~ : String)
  Select(id~ : NodeId, index~ : Int32)
  Slide(id~ : NodeId, value~ : Double)
  KeyDown(key~ : @spec.Key, mods~ : @spec.Modifiers, repeat~ : Bool)
  KeyUp(key~ : @spec.Key, mods~ : @spec.Modifiers)
  Text(String)
  Pointer(
    kind~ : @spec.PointerKind,
    x~ : Double,
    y~ : Double,
    button~ : @spec.PointerButton?,
    mods~ : @spec.Modifiers,
  )
  Scroll(dx~ : Double, dy~ : Double, x~ : Double, y~ : Double)
  Focus(NodeId)
  Blur(NodeId)
  Hover(id~ : NodeId, entered~ : Bool)
  ImePreedit(text~ : String, cursor_start~ : Int32, cursor_end~ : Int32)
  ImeCommit(String)
  FileDrop(paths~ : Array[String], x~ : Double, y~ : Double)
}

///|
pub fn UiEvent::kind(self : UiEvent) -> EventKind {
  match self {
    Click(_) => Click
    Toggle(..) => Toggle
    Change(..) => Change
    Submit(..) => Submit
    Select(..) => Select
    Slide(..) => Slide
    KeyDown(..) => KeyDown
    KeyUp(..) => KeyUp
    Text(_) => Text
    Pointer(..) => Pointer
    Scroll(..) => Scroll
    Focus(_) => Focus
    Blur(_) => Blur
    Hover(..) => Hover
    ImePreedit(..) => ImePreedit
    ImeCommit(_) => ImeCommit
    FileDrop(..) => FileDrop
  }
}

///|
pub struct Listener[Msg] {
  kind : EventKind
  phase : Phase
  handler : (EventCtx, UiEvent) -> Msg?
}

///|
pub fn[Msg] Listener::new(
  kind : EventKind,
  handler : (EventCtx, UiEvent) -> Msg?,
  phase~ : Phase = Bubble,
) -> Listener[Msg] {
  { kind, phase, handler, }
}

///|
#derive(Eq, Debug)
pub(all) struct Shortcut {
  key : @spec.Key
  mods : @spec.Modifiers
}

///|
pub fn Shortcut::new(
  key : @spec.Key,
  mods~ : @spec.Modifiers = @spec.Modifiers::none(),
) -> Shortcut {
  { key, mods, }
}

///|
priv struct KeyBinding[Msg] {
  shortcut : Shortcut
  scope : NodeId?
  handler : () -> Msg
}

///|
/// Global or subtree-scoped keyboard shortcut registry.
pub struct KeyMap[Msg] {
  priv bindings : Array[KeyBinding[Msg]]
}

///|
pub fn[Msg] KeyMap::new() -> KeyMap[Msg] {
  { bindings: [], }
}

///|
pub fn[Msg] KeyMap::bind(
  self : KeyMap[Msg],
  shortcut : Shortcut,
  msg : Msg,
  scope~ : NodeId? = None,
) -> KeyMap[Msg] {
  self.bindings.push({ shortcut, scope, handler: fn() { msg }, })
  self
}

///|
pub fn[Msg] KeyMap::bind_fn(
  self : KeyMap[Msg],
  shortcut : Shortcut,
  handler : () -> Msg,
  scope~ : NodeId? = None,
) -> KeyMap[Msg] {
  self.bindings.push({ shortcut, scope, handler, })
  self
}

///|
pub fn[Msg] KeyMap::match_key(
  self : KeyMap[Msg],
  key : @spec.Key,
  mods : @spec.Modifiers,
  focused_path~ : Array[NodeId] = [],
) -> Msg? {
  // Prefer subtree-scoped bindings over global bindings.
  for b in self.bindings {
    if b.shortcut.key == key && b.shortcut.mods == mods {
      match b.scope {
        Some(target_scope) =>
          for id in focused_path {
            if id == target_scope {
              return Some((b.handler)())
            }
          }
        None => ()
      }
    }
  }
  for b in self.bindings {
    if b.shortcut.key == key && b.shortcut.mods == mods && b.scope is None {
      return Some((b.handler)())
    }
  }
  None
}

///|
pub struct DispatchResult[Msg] {
  messages : Array[Msg]
  default_prevented : Bool
}

///|
/// Dispatch `event` along `path` (root .. target):
/// 1) Capture phase (root -> parent)
/// 2) Target phase (target)
/// 3) Bubble phase (parent -> root)
pub fn[Msg] dispatch_path(
  path : Array[(NodeId, Array[Listener[Msg]])],
  event : UiEvent,
) -> DispatchResult[Msg] {
  if path.is_empty() {
    return { messages: [], default_prevented: false, }
  }
  let target_idx = path.length() - 1
  let target_id = path[target_idx].0
  let kind = event.kind()
  let messages : Array[Msg] = []
  let mut stopped = false
  let mut prevented = false

  // 1. Capture: root -> parent
  for i in 0..<target_idx {
    if stopped {
      break
    }
    let (node_id, listeners) = path[i]
    for l in listeners {
      if l.kind == kind && l.phase == Capture {
        let ctx = EventCtx::new(Capture, target_id, node_id)
        match (l.handler)(ctx, event) {
          Some(m) => messages.push(m)
          None => ()
        }
        if ctx.is_default_prevented() {
          prevented = true
        }
        if ctx.is_stopped() {
          stopped = true
          break
        }
      }
    }
  }

  // 2. Target: both Capture and Bubble listeners on the target node
  if !stopped {
    let (node_id, listeners) = path[target_idx]
    for l in listeners {
      if l.kind == kind {
        let ctx = EventCtx::new(Target, target_id, node_id)
        match (l.handler)(ctx, event) {
          Some(m) => messages.push(m)
          None => ()
        }
        if ctx.is_default_prevented() {
          prevented = true
        }
        if ctx.is_stopped() {
          stopped = true
          break
        }
      }
    }
  }

  // 3. Bubble: parent -> root
  if !stopped {
    let mut i = target_idx - 1
    while i >= 0 {
      let (node_id, listeners) = path[i]
      for l in listeners {
        if l.kind == kind && l.phase == Bubble {
          let ctx = EventCtx::new(Bubble, target_id, node_id)
          match (l.handler)(ctx, event) {
            Some(m) => messages.push(m)
            None => ()
          }
          if ctx.is_default_prevented() {
            prevented = true
          }
          if ctx.is_stopped() {
            stopped = true
            break
          }
        }
      }
      if stopped {
        break
      }
      i = i - 1
    }
  }

  { messages, default_prevented: prevented, }
}
