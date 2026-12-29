///|
/// Stable semantic node identifier shared across GUI and TUI trees.
#derive(Eq, Debug, Hash)
pub(all) struct NodeId(String)

///|
pub fn NodeId::new(id : String) -> NodeId {
  NodeId(id)
}

///|
pub fn NodeId::value(self : NodeId) -> String {
  let NodeId(s) = self
  s
}

///|
pub fn NodeId::child(self : NodeId, suffix : String) -> NodeId {
  let NodeId(s) = self
  NodeId("\{s}/\{suffix}")
}

///|
/// Cardinal direction for two-dimensional spatial focus navigation.
#derive(Eq, Debug)
pub(all) enum NavDir {
  Up
  Down
  Left
  Right
}

///|
priv struct FocusTrap {
  allowed : Array[NodeId]
  saved_focus : NodeId?
}

///|
/// Unified focus-ring manager supporting linear (`Tab`/`Shift+Tab`),
/// 2D spatial arrow navigation, pointer focus, and modal focus traps.
struct FocusRing {
  mut order : Array[NodeId]
  mut current_id : NodeId?
  traps : Array[FocusTrap]
}

///|
pub fn FocusRing::new() -> FocusRing {
  { order: [], current_id: None, traps: [], }
}

///|
fn FocusRing::active_order(self : FocusRing) -> Array[NodeId] {
  if self.traps.is_empty() {
    self.order
  } else {
    let top = self.traps[self.traps.length() - 1]
    let out : Array[NodeId] = []
    for id in self.order {
      for a in top.allowed {
        if id == a {
          out.push(id)
          break
        }
      }
    }
    if out.is_empty() {
      top.allowed
    } else {
      out
    }
  }
}

///|
/// Push a modal focus trap restricting Tab/spatial navigation to `ids`.
pub fn FocusRing::push_trap(self : FocusRing, ids : Array[NodeId]) -> Unit {
  self.traps.push({ allowed: ids.copy(), saved_focus: self.current_id, })
  if !ids.is_empty() {
    let mut inside = false
    match self.current_id {
      Some(cur) =>
        for id in ids {
          if id == cur {
            inside = true
            break
          }
        }
      None => ()
    }
    if !inside {
      self.current_id = Some(ids[0])
    }
  }
}

///|
/// Pop the topmost modal focus trap and restore the previously focused node.
pub fn FocusRing::pop_trap(self : FocusRing) -> NodeId? {
  match self.traps.pop() {
    Some(trap) => {
      self.current_id = trap.saved_focus
      self.current_id
    }
    None => self.current_id
  }
}

///|
/// Returns true when a modal focus trap is currently active.
pub fn FocusRing::is_trapped(self : FocusRing) -> Bool {
  !self.traps.is_empty()
}

///|
pub fn FocusRing::set_order(self : FocusRing, ids : Array[NodeId]) -> Unit {
  self.order = ids.copy()
  match self.current_id {
    Some(cur) => {
      let mut found = false
      for id in self.order {
        if id == cur {
          found = true
          break
        }
      }
      if !found {
        self.current_id = None
      }
    }
    None => ()
  }
}

///|
pub fn FocusRing::current(self : FocusRing) -> NodeId? {
  self.current_id
}

///|
pub fn FocusRing::focus(self : FocusRing, id : NodeId) -> (NodeId?, NodeId?) {
  let prev = self.current_id
  if prev == Some(id) {
    return (None, None)
  }
  self.current_id = Some(id)
  (prev, Some(id))
}

///|
pub fn FocusRing::blur(self : FocusRing) -> NodeId? {
  let prev = self.current_id
  self.current_id = None
  prev
}

///|
pub fn FocusRing::next(self : FocusRing) -> (NodeId?, NodeId?) {
  let ord = self.active_order()
  if ord.is_empty() {
    return (None, None)
  }
  let prev = self.current_id
  let next_id = match prev {
    None => ord[0]
    Some(cur) => {
      let mut idx = -1
      for i, id in ord {
        if id == cur {
          idx = i
          break
        }
      }
      if idx < 0 {
        ord[0]
      } else {
        ord[(idx + 1) % ord.length()]
      }
    }
  }
  self.current_id = Some(next_id)
  if prev == Some(next_id) {
    (None, None)
  } else {
    (prev, Some(next_id))
  }
}

///|
pub fn FocusRing::prev(self : FocusRing) -> (NodeId?, NodeId?) {
  let ord = self.active_order()
  if ord.is_empty() {
    return (None, None)
  }
  let prev = self.current_id
  let next_id = match prev {
    None => ord[ord.length() - 1]
    Some(cur) => {
      let mut idx = -1
      for i, id in ord {
        if id == cur {
          idx = i
          break
        }
      }
      if idx <= 0 {
        ord[ord.length() - 1]
      } else {
        ord[idx - 1]
      }
    }
  }
  self.current_id = Some(next_id)
  if prev == Some(next_id) {
    (None, None)
  } else {
    (prev, Some(next_id))
  }
}

///|
/// Move focus in a 2D direction using Euclidean cone projection over `boxes`.
pub fn FocusRing::move_spatial(
  self : FocusRing,
  dir : NavDir,
  boxes : ArrayView[HitBox],
) -> (NodeId?, NodeId?) {
  let trap : Array[NodeId]? = if self.traps.is_empty() {
    None
  } else {
    Some(self.traps[self.traps.length() - 1].allowed)
  }
  match self.current_id {
    None => self.next()
    Some(cur) =>
      match spatial_next(cur, dir, boxes, trap) {
        Some(target) => self.focus(target)
        None => (None, None)
      }
  }
}
