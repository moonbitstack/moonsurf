// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
test "store hmr export/restore and schema mismatch" {
  let s : @store.Store[Int32, Int32] = @store.Store::new(0, fn(st, a) { st + a })
  s.dispatch(10)
  s.dispatch(5)
  let env = s.export_hmr(schema_hash=42UL, encode=fn(v) { v.to_string() })
  assert_eq(env.cursor, 2)

  let s2 : @store.Store[Int32, Int32] = @store.Store::new(0, fn(st, a) {
    st + a
  })
  s2.dispatch(0)
  s2.dispatch(0)
  s2.restore_hmr(env, schema_hash=42UL, decode=fn(txt) {
    if txt == "15" {
      Some(15)
    } else {
      None
    }
  })
  assert_eq(s2.get(), 15)

  let mut mismatched = false
  s2.restore_hmr(env, schema_hash=99UL, decode=fn(_) { Some(0) }) catch {
    @store.SchemaMismatch(..) => mismatched = true
    _ => ()
  }
  assert_true(mismatched)
}

///|
test "crdt store hmr roundtrip preserves replicated state" {
  let a = @store.CrdtStore::new("a")
  a.put("title", @doc.DocValue::Str("moon"))
  let env = a.export_hmr(schema_hash=7UL)
  assert_true(env.is_crdt)
  let b = @store.CrdtStore::new("b")
  b.restore_hmr(env, schema_hash=7UL)
  assert_eq(b.get("title"), Some(@doc.DocValue::Str("moon")))
}

///|
test "selector memoizes unchanged derived values" {
  let sel : @store.Selector[Int32, Int32] = @store.Selector::new(fn(x) {
    x / 10
  })
  let (v1, c1) = sel.select(12)
  assert_eq(v1, 1)
  assert_true(c1)
  let (v2, c2) = sel.select(19)
  assert_eq(v2, 1)
  assert_false(c2)
  assert_eq(sel.hits(), 1)
  assert_eq(sel.computes(), 1)
}
