// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// Local-first collaborative state store backed by `@doc.DocCrdt` with
/// snapshot time-travel (`undo` / `redo` / `jump`), subscriber notifications,
/// and optional `Storage` persistence.
pub struct CrdtStore {
  doc : @doc.DocCrdt
  history : Array[Map[String, @doc.DocValue]]
  mut cursor : Int32
  max_history : Int32
  listeners : Array[(Map[String, @doc.DocValue]) -> Unit]
  storage : (&Storage, String, (Map[String, @doc.DocValue]) -> String)?
}

///|
fn extract_snapshot(doc : @doc.DocCrdt) -> Map[String, @doc.DocValue] {
  let snap : Map[String, @doc.DocValue] = Map([])
  for k, pair in doc.fields {
    match pair.0 {
      Some(v) => snap[k] = v
      None => ()
    }
  }
  snap
}

///|
fn copy_snapshot(
  snap : Map[String, @doc.DocValue],
) -> Map[String, @doc.DocValue] {
  let out : Map[String, @doc.DocValue] = Map([])
  for k, v in snap {
    out[k] = v
  }
  out
}

///|
fn CrdtStore::commit_snapshot(self : CrdtStore) -> Unit {
  let snap = extract_snapshot(self.doc)
  while self.history.length() > self.cursor + 1 {
    ignore(self.history.pop())
  }
  self.history.push(snap)
  if self.max_history > 0 && self.history.length() > self.max_history {
    let overflow = self.history.length() - self.max_history
    for _i in 0..<overflow {
      ignore(self.history.remove(0))
    }
  }
  self.cursor = self.history.length() - 1
  self.notify()
}

///|
fn CrdtStore::notify(self : CrdtStore) -> Unit {
  let snap = self.snapshot()
  match self.storage {
    Some((stor, key, encode)) => stor.save(key, encode(snap))
    None => ()
  }
  for f in self.listeners {
    f(copy_snapshot(snap))
  }
}

///|
/// Creates a new `CrdtStore` for `replica_id`.
pub fn CrdtStore::new(
  replica_id : String,
  max_history~ : Int32 = 64,
  storage? : (&Storage, String, (Map[String, @doc.DocValue]) -> String),
) -> CrdtStore {
  let doc = @doc.DocCrdt::new(@crdt_spec.ReplicaId::new(replica_id))
  let init : Map[String, @doc.DocValue] = Map([])
  { doc, history: [init], cursor: 0, max_history, listeners: [], storage, }
}

///|
/// Inserts or updates `key` with `value`.
pub fn CrdtStore::put(
  self : CrdtStore,
  key : String,
  value : @doc.DocValue,
  now_ms~ : UInt64 = 0UL,
) -> Unit {
  self.doc.put(key, value, now_ms~)
  self.commit_snapshot()
}

///|
/// Deletes `key` via CRDT tombstone.
pub fn CrdtStore::delete(
  self : CrdtStore,
  key : String,
  now_ms~ : UInt64 = 0UL,
) -> Unit {
  self.doc.delete(key, now_ms~)
  self.commit_snapshot()
}

///|
/// Reads `key` from the active time-travel cursor snapshot.
pub fn CrdtStore::get(self : CrdtStore, key : String) -> @doc.DocValue? {
  self.history[self.cursor].get(key)
}

///|
/// Returns a copy of the active snapshot at `cursor`.
pub fn CrdtStore::snapshot(self : CrdtStore) -> Map[String, @doc.DocValue] {
  copy_snapshot(self.history[self.cursor])
}

///|
/// Returns the CRDT version vector of the underlying replica.
pub fn CrdtStore::state_vector(self : CrdtStore) -> @crdt_spec.VersionVector {
  self.doc.state_vector()
}

///|
/// Returns operations generated after `since`.
pub fn CrdtStore::delta_since(
  self : CrdtStore,
  since : @crdt_spec.VersionVector,
) -> Array[@doc.DocOp] {
  self.doc.delta_since(since)
}

///|
/// Encodes operations generated after `since` into binary wire bytes.
pub fn CrdtStore::encode_delta_since(
  self : CrdtStore,
  since : @crdt_spec.VersionVector,
) -> Bytes {
  @doc.encode_delta(self.doc.delta_since(since))
}

///|
/// Applies decoded CRDT operations from another replica.
pub fn CrdtStore::apply_delta(
  self : CrdtStore,
  ops : Array[@doc.DocOp],
) -> Unit {
  self.doc.apply_delta(ops)
  self.commit_snapshot()
}

///|
/// Decodes binary wire delta bytes and applies them to this store.
pub fn CrdtStore::apply_encoded_delta(
  self : CrdtStore,
  bytes : BytesView,
) -> Unit raise @doc.DocDecodeError {
  let ops = @doc.decode_delta(bytes)
  self.apply_delta(ops)
}

///|
/// Merges another `CrdtStore` replica state into this store.
pub fn CrdtStore::merge(self : CrdtStore, other : CrdtStore) -> Unit {
  self.doc.merge(other.doc)
  self.commit_snapshot()
}

///|
/// Subscribes a listener invoked on state changes and time-travel jumps.
pub fn CrdtStore::subscribe(
  self : CrdtStore,
  listener : (Map[String, @doc.DocValue]) -> Unit,
) -> Unit {
  self.listeners.push(listener)
}

///|
/// Steps backward one snapshot in local history.
pub fn CrdtStore::undo(self : CrdtStore) -> Bool {
  if self.cursor <= 0 {
    false
  } else {
    self.cursor = self.cursor - 1
    self.notify()
    true
  }
}

///|
/// Steps forward one snapshot in local history.
pub fn CrdtStore::redo(self : CrdtStore) -> Bool {
  if self.cursor + 1 >= self.history.length() {
    false
  } else {
    self.cursor = self.cursor + 1
    self.notify()
    true
  }
}

///|
/// Jumps to snapshot `index` in local history.
pub fn CrdtStore::jump(self : CrdtStore, index : Int32) -> Bool {
  if index < 0 || index >= self.history.length() {
    false
  } else {
    self.cursor = index
    self.notify()
    true
  }
}

///|
/// Number of snapshots recorded in local history.
pub fn CrdtStore::history_len(self : CrdtStore) -> Int32 {
  self.history.length()
}
