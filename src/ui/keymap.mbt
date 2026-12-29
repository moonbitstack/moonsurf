// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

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
/// Multi-key chord sequence (e.g. `Ctrl+K` then `Ctrl+S`) with timeout.
#derive(Eq, Debug)
pub(all) struct KeyChord {
  steps : Array[Shortcut]
  timeout_ms : Double
}

///|
pub fn KeyChord::new(
  steps : Array[Shortcut],
  timeout_ms~ : Double = 1000.0,
) -> KeyChord {
  { steps, timeout_ms, }
}

///|
priv struct KeyBinding[Msg] {
  chord : Array[Shortcut]
  scope : NodeId?
  handler : () -> Msg
}

///|
/// Global or subtree-scoped keyboard shortcut registry supporting single keys
/// and multi-key chord sequences.
struct KeyMap[Msg] {
  bindings : Array[KeyBinding[Msg]]
  mut pending : Array[Shortcut]
  mut last_key_ms : Double
}

///|
pub fn[Msg] KeyMap::new() -> KeyMap[Msg] {
  { bindings: [], pending: [], last_key_ms: 0.0, }
}

///|
pub fn[Msg] KeyMap::bind(
  self : KeyMap[Msg],
  shortcut : Shortcut,
  msg : Msg,
  scope? : NodeId,
) -> KeyMap[Msg] {
  self.bindings.push({ chord: [shortcut], scope, handler: fn() { msg }, })
  self
}

///|
pub fn[Msg] KeyMap::bind_fn(
  self : KeyMap[Msg],
  shortcut : Shortcut,
  handler : () -> Msg,
  scope? : NodeId,
) -> KeyMap[Msg] {
  self.bindings.push({ chord: [shortcut], scope, handler, })
  self
}

///|
pub fn[Msg] KeyMap::bind_chord(
  self : KeyMap[Msg],
  chord : KeyChord,
  msg : Msg,
  scope? : NodeId,
) -> KeyMap[Msg] {
  if !chord.steps.is_empty() {
    self.bindings.push({
      chord: chord.steps.copy(),
      scope,
      handler: fn() { msg },
    })
  }
  self
}

///|
/// Reset any in-progress multi-key chord state.
pub fn[Msg] KeyMap::reset_chord(self : KeyMap[Msg]) -> Unit {
  self.pending = []
}

///|
fn in_scope(scope : NodeId?, focused_path : Array[NodeId]) -> Bool {
  match scope {
    None => true
    Some(target_scope) => {
      for id in focused_path {
        if id == target_scope {
          return true
        }
      }
      false
    }
  }
}

///|
fn chord_eq(a : Array[Shortcut], b : Array[Shortcut]) -> Bool {
  if a.length() != b.length() {
    return false
  }
  for i in 0..<a.length() {
    if a[i] != b[i] {
      return false
    }
  }
  true
}

///|
fn chord_is_prefix(prefix : Array[Shortcut], full : Array[Shortcut]) -> Bool {
  if prefix.length() >= full.length() {
    return false
  }
  for i in 0..<prefix.length() {
    if prefix[i] != full[i] {
      return false
    }
  }
  true
}

///|
pub fn[Msg] KeyMap::match_key(
  self : KeyMap[Msg],
  key : @spec.Key,
  mods : @spec.Modifiers,
  focused_path~ : Array[NodeId] = [],
  now_ms~ : Double = 0.0,
  chord_timeout_ms~ : Double = 1000.0,
) -> Msg? {
  if !self.pending.is_empty() && now_ms > self.last_key_ms + chord_timeout_ms {
    self.pending = []
  }
  let cur = Shortcut::new(key, mods~)
  let seq = self.pending.copy()
  seq.push(cur)
  self.last_key_ms = now_ms

  for b in self.bindings {
    if b.scope is Some(_) &&
      in_scope(b.scope, focused_path) &&
      chord_eq(b.chord, seq) {
      self.pending = []
      return Some((b.handler)())
    }
  }
  for b in self.bindings {
    if b.scope is None && chord_eq(b.chord, seq) {
      self.pending = []
      return Some((b.handler)())
    }
  }
  for b in self.bindings {
    if in_scope(b.scope, focused_path) && chord_is_prefix(seq, b.chord) {
      self.pending = seq
      return None
    }
  }
  if !self.pending.is_empty() {
    self.pending = []
    return self.match_key(key, mods, focused_path~, now_ms~, chord_timeout_ms~)
  }
  self.pending = []
  None
}
