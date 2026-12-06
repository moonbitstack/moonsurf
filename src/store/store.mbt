///|
/// Synchronous persistence contract for client state containers.
pub(open) trait Storage {
  fn load(Self, String) -> String?
  fn save(Self, String, String) -> Unit
}

///|
/// In-memory Storage implementation.
pub struct MemStorage {
  entries : Map[String, String]
}

///|
/// Create an empty MemStorage.
pub fn MemStorage::new() -> MemStorage {
  { entries: {}, }
}

///|
pub impl Storage for MemStorage with fn load(self, key) {
  self.entries.get(key)
}

///|
pub impl Storage for MemStorage with fn save(self, key, value) {
  self.entries[key] = value
}

///|
/// Unidirectional synchronous state container with undo/redo history and persistence hook.
pub struct Store[S, A] {
  mut state : S
  reducer : (S, A) -> S
  history : Array[S]
  mut cursor : Int32
  max_history : Int32
  listeners : Array[(S) -> Unit]
  storage : (&Storage, String, (S) -> String)?
}

///|
/// Create a Store with initial state and reducer.
pub fn[S, A] Store::new(
  initial : S,
  reducer : (S, A) -> S,
  max_history~ : Int32 = 64,
  storage~ : (&Storage, String, (S) -> String)? = None,
) -> Store[S, A] {
  {
    state: initial,
    reducer,
    history: [initial],
    cursor: 0,
    max_history: if max_history < 1 {
      1
    } else {
      max_history
    },
    listeners: [],
    storage,
  }
}

///|
/// Current state snapshot.
pub fn[S, A] Store::get(self : Store[S, A]) -> S {
  self.state
}

///|
/// Subscribe a listener invoked on every state change.
pub fn[S, A] Store::subscribe(
  self : Store[S, A],
  listener : (S) -> Unit,
) -> Unit {
  self.listeners.push(listener)
}

///|
fn[S, A] Store::commit_change(self : Store[S, A]) -> Unit {
  match self.storage {
    Some((st, key, encode)) => st.save(key, encode(self.state))
    None => ()
  }
  for f in self.listeners {
    f(self.state)
  }
}

///|
/// Dispatch an action, updating state, truncating redo branch, and notifying listeners.
pub fn[S, A] Store::dispatch(self : Store[S, A], action : A) -> Unit {
  let next = (self.reducer)(self.state, action)
  while self.history.length() > self.cursor + 1 {
    self.history.pop() |> ignore
  }
  self.history.push(next)
  while self.history.length() > self.max_history {
    self.history.remove(0) |> ignore
  }
  self.cursor = self.history.length() - 1
  self.state = next
  self.commit_change()
}

///|
/// Undo to the previous state in history, returning true if moved.
pub fn[S, A] Store::undo(self : Store[S, A]) -> Bool {
  if self.cursor <= 0 {
    return false
  }
  self.cursor -= 1
  self.state = self.history[self.cursor]
  self.commit_change()
  true
}

///|
/// Redo to the next state in history, returning true if moved.
pub fn[S, A] Store::redo(self : Store[S, A]) -> Bool {
  if self.cursor + 1 >= self.history.length() {
    return false
  }
  self.cursor += 1
  self.state = self.history[self.cursor]
  self.commit_change()
  true
}

///|
/// Jump directly to a recorded history index.
pub fn[S, A] Store::jump(self : Store[S, A], index : Int32) -> Bool {
  if index < 0 || index >= self.history.length() {
    return false
  }
  self.cursor = index
  self.state = self.history[index]
  self.commit_change()
  true
}

///|
/// Number of snapshots in history.
pub fn[S, A] Store::history_len(self : Store[S, A]) -> Int32 {
  self.history.length()
}
