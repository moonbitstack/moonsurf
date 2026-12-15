// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
test "CrdtStore concurrent replicas converge via wire delta and merge" {
  let mem = @store.MemStorage::new()
  let a = @store.CrdtStore::new(
    "replica-a",
    storage=(mem, "crdt", fn(snap) { snap.length().to_string() }),
  )
  let b = @store.CrdtStore::new("replica-b")

  let mut events = 0
  a.subscribe(fn(_snap) { events = events + 1 })

  a.put("theme", @doc.DocValue::Str("dark"), now_ms=10UL)
  b.put("zoom", @doc.DocValue::Int(125L), now_ms=12UL)
  assert_eq(events, 1)
  assert_eq(@store.Storage::load(mem, "crdt"), Some("1"))

  let wire_from_b = b.encode_delta_since(a.state_vector())
  a.apply_encoded_delta(wire_from_b)
  b.merge(a)

  assert_eq(a.get("theme"), Some(@doc.DocValue::Str("dark")))
  assert_eq(a.get("zoom"), Some(@doc.DocValue::Int(125L)))
  assert_eq(b.snapshot(), a.snapshot())

  a.delete("theme", now_ms=20UL)
  b.apply_delta(a.delta_since(b.state_vector()))
  assert_eq(b.get("theme"), None)
}

///|
test "CrdtStore 3-replica out-of-order convergence, idempotence, and tombstone re-put" {
  let r1 = @store.CrdtStore::new("r1")
  let r2 = @store.CrdtStore::new("r2")
  let r3 = @store.CrdtStore::new("r3")

  r1.put("title", @doc.DocValue::Str("v1"), now_ms=100UL)
  r2.put("title", @doc.DocValue::Str("v2"), now_ms=200UL)
  r3.put("mode", @doc.DocValue::Bool(true), now_ms=150UL)

  let d1 = r1.encode_delta_since(@crdt_spec.VersionVector::new())
  let d2 = r2.encode_delta_since(@crdt_spec.VersionVector::new())
  let d3 = r3.encode_delta_since(@crdt_spec.VersionVector::new())

  // Deliver in reverse/out-of-order and apply duplicate deltas for idempotence
  r1.apply_encoded_delta(d3)
  r1.apply_encoded_delta(d2)
  r1.apply_encoded_delta(d2)
  r2.apply_encoded_delta(d1)
  r2.apply_encoded_delta(d3)
  r3.apply_encoded_delta(d2)
  r3.apply_encoded_delta(d1)

  assert_eq(r1.snapshot(), r2.snapshot())
  assert_eq(r2.snapshot(), r3.snapshot())
  assert_eq(r1.get("title"), Some(@doc.DocValue::Str("v2")))

  // Tombstone delete followed by newer re-put must resurrect cleanly
  r1.delete("title", now_ms=250UL)
  r2.merge(r1)
  assert_eq(r2.get("title"), None)
  r2.put("title", @doc.DocValue::Str("v3"), now_ms=300UL)
  r1.merge(r2)
  assert_eq(r1.get("title"), Some(@doc.DocValue::Str("v3")))
}

///|
test "CrdtStore rejects malformed wire delta and enforces max_history eviction" {
  let s = @store.CrdtStore::new("local", max_history=3)
  let bad = Bytes::from_array([b'\xff', b'\x00', b'\x01'])
  let mut rejected = false
  s.apply_encoded_delta(bad) catch {
    _ => rejected = true
  }
  assert_true(rejected)

  s.put("k", @doc.DocValue::Int(1L), now_ms=1UL)
  s.put("k", @doc.DocValue::Int(2L), now_ms=2UL)
  s.put("k", @doc.DocValue::Int(3L), now_ms=3UL)
  // Initial + 3 puts = 4 snapshots, bounded by max_history=3
  assert_eq(s.history_len(), 3)
  assert_true(s.undo())
  assert_eq(s.get("k"), Some(@doc.DocValue::Int(2L)))
  assert_true(s.undo())
  assert_eq(s.get("k"), Some(@doc.DocValue::Int(1L)))
  assert_false(s.undo())
  assert_true(s.jump(2))
  assert_eq(s.get("k"), Some(@doc.DocValue::Int(3L)))
  assert_false(s.redo())
}
