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
/// Unified focus-ring manager for keyboard (`Tab`/`Shift+Tab`) and pointer focus.
pub struct FocusRing {
  priv mut order : Array[NodeId]
  priv mut current_id : NodeId?
}

///|
pub fn FocusRing::new() -> FocusRing {
  { order: [], current_id: None, }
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
  if self.order.is_empty() {
    return (None, None)
  }
  let prev = self.current_id
  let next_id = match prev {
    None => self.order[0]
    Some(cur) => {
      let mut idx = -1
      for i, id in self.order {
        if id == cur {
          idx = i
          break
        }
      }
      if idx < 0 {
        self.order[0]
      } else {
        self.order[(idx + 1) % self.order.length()]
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
  if self.order.is_empty() {
    return (None, None)
  }
  let prev = self.current_id
  let next_id = match prev {
    None => self.order[self.order.length() - 1]
    Some(cur) => {
      let mut idx = -1
      for i, id in self.order {
        if id == cur {
          idx = i
          break
        }
      }
      if idx <= 0 {
        self.order[self.order.length() - 1]
      } else {
        self.order[idx - 1]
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
