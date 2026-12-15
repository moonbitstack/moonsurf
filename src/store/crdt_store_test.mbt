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
test "CrdtStore time-travel undo redo and jump" {
  let s = @store.CrdtStore::new("local")
  s.put("k", @doc.DocValue::Int(1L), now_ms=1UL)
  s.put("k", @doc.DocValue::Int(2L), now_ms=2UL)
  assert_eq(s.history_len(), 3)
  assert_true(s.undo())
  assert_eq(s.get("k"), Some(@doc.DocValue::Int(1L)))
  assert_true(s.undo())
  assert_eq(s.get("k"), None)
  assert_true(s.jump(2))
  assert_eq(s.get("k"), Some(@doc.DocValue::Int(2L)))
  assert_false(s.redo())
}
