// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// Errors raised when restoring an incompatible or corrupt HMR snapshot.
#derive(Eq, Debug)
pub(all) suberror HmrError {
  SchemaMismatch(expected~ : UInt64, actual~ : UInt64)
  DecodeFailed(String)
}

///|
/// Versioned snapshot envelope for state-preserving Hot Module Replacement.
#derive(Eq, Debug)
pub(all) struct HmrEnvelope {
  schema_hash : UInt64
  cursor : Int32
  payload : String
  is_crdt : Bool
}

///|
/// Encode bytes as lowercase hex for text-safe HMR transport.
fn bytes_to_hex(bytes : Bytes) -> String {
  let digits = "0123456789abcdef"
  let buf = StringBuilder()
  for i in 0..<bytes.length() {
    let b = bytes[i].to_int()
    buf.write_char(digits[(b >> 4) & 0x0f].to_int().unsafe_to_char())
    buf.write_char(digits[b & 0x0f].to_int().unsafe_to_char())
  }
  buf.to_string()
}

///|
fn hex_nibble(ch : Int32) -> Int32? {
  if ch >= 0x30 && ch <= 0x39 {
    Some(ch - 0x30)
  } else if ch >= 0x61 && ch <= 0x66 {
    Some(ch - 0x61 + 10)
  } else if ch >= 0x41 && ch <= 0x46 {
    Some(ch - 0x41 + 10)
  } else {
    None
  }
}

///|
fn hex_to_bytes(hex : String) -> Bytes? {
  let n = hex.length()
  if n % 2 != 0 {
    return None
  }
  let out : Array[Byte] = []
  let mut i = 0
  while i < n {
    let hi = match hex_nibble(hex[i].to_int()) {
      Some(v) => v
      None => return None
    }
    let lo = match hex_nibble(hex[i + 1].to_int()) {
      Some(v) => v
      None => return None
    }
    out.push(((hi << 4) | lo).to_byte())
    i += 2
  }
  Some(Bytes::from_array(out))
}

///|
/// Export the active `Store` state and history cursor into an `HmrEnvelope`.
pub fn[S, A] Store::export_hmr(
  self : Store[S, A],
  schema_hash~ : UInt64,
  encode~ : (S) -> String,
) -> HmrEnvelope {
  {
    schema_hash,
    cursor: self.cursor,
    payload: encode(self.state),
    is_crdt: false,
  }
}

///|
/// Restore a `Store` from an `HmrEnvelope` when `schema_hash` matches.
pub fn[S, A] Store::restore_hmr(
  self : Store[S, A],
  env : HmrEnvelope,
  schema_hash~ : UInt64,
  decode~ : (String) -> S?,
) -> Unit raise HmrError {
  if env.schema_hash != schema_hash {
    raise SchemaMismatch(expected=schema_hash, actual=env.schema_hash)
  }
  match decode(env.payload) {
    Some(s) => {
      self.state = s
      if self.history.is_empty() {
        self.history.push(s)
        self.cursor = 0
      } else {
        let idx = if env.cursor < 0 {
          0
        } else if env.cursor >= self.history.length() {
          self.history.length() - 1
        } else {
          env.cursor
        }
        self.cursor = idx
        self.history[idx] = s
      }
      self.commit_change()
    }
    None => raise DecodeFailed("store payload decode returned None")
  }
}

///|
/// Export the underlying `CrdtStore` delta state and cursor into an `HmrEnvelope`.
pub fn CrdtStore::export_hmr(
  self : CrdtStore,
  schema_hash~ : UInt64,
) -> HmrEnvelope {
  let empty_vv = @crdt_spec.VersionVector::new()
  let bytes = self.encode_delta_since(empty_vv)
  {
    schema_hash,
    cursor: self.cursor,
    payload: bytes_to_hex(bytes),
    is_crdt: true,
  }
}

///|
/// Restore a `CrdtStore` from a compatible `HmrEnvelope`.
pub fn CrdtStore::restore_hmr(
  self : CrdtStore,
  env : HmrEnvelope,
  schema_hash~ : UInt64,
) -> Unit raise HmrError {
  if env.schema_hash != schema_hash {
    raise SchemaMismatch(expected=schema_hash, actual=env.schema_hash)
  }
  let bytes = match hex_to_bytes(env.payload) {
    Some(b) => b
    None => raise DecodeFailed("invalid hex payload")
  }
  self.apply_encoded_delta(bytes[:]) catch {
    _ => raise DecodeFailed("crdt delta decode failed")
  }
  let max_idx = self.history.length() - 1
  self.cursor = if env.cursor < 0 {
    0
  } else if env.cursor > max_idx {
    max_idx
  } else {
    env.cursor
  }
  self.notify()
}

///|
/// Memoized derived state selector suppressing redundant recomputation.
pub struct Selector[S, V] {
  project : (S) -> V
  mut cached : V?
  mut hit_count : Int32
  mut compute_count : Int32
}

///|
/// Create a new memoized `Selector`.
pub fn[S, V] Selector::new(project : (S) -> V) -> Selector[S, V] {
  { project, cached: None, hit_count: 0, compute_count: 0, }
}

///|
/// Evaluate the selector against `state`, returning `(value, changed)`.
pub fn[S, V : Eq] Selector::select(
  self : Selector[S, V],
  state : S,
) -> (V, Bool) {
  let next = (self.project)(state)
  match self.cached {
    Some(prev) if prev == next => {
      self.hit_count += 1
      (prev, false)
    }
    _ => {
      self.compute_count += 1
      self.cached = Some(next)
      (next, true)
    }
  }
}

///|
/// Number of calls where the derived value was structurally unchanged.
pub fn[S, V] Selector::hits(self : Selector[S, V]) -> Int32 {
  self.hit_count
}

///|
/// Number of calls where the derived value changed.
pub fn[S, V] Selector::computes(self : Selector[S, V]) -> Int32 {
  self.compute_count
}
