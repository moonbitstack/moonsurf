///|
test "store dispatch undo redo and storage" {
  let mem = @store.MemStorage::new()
  let s : @store.Store[Int32, Int32] = @store.Store::new(
    0,
    fn(st, delta) { st + delta },
    storage=Some((mem, "count", fn(v) { v.to_string() })),
  )
  s.dispatch(5)
  s.dispatch(3)
  assert_eq(s.get(), 8)
  assert_eq(@store.Storage::load(mem, "count"), Some("8"))
  assert_true(s.undo())
  assert_eq(s.get(), 5)
  assert_true(s.redo())
  assert_eq(s.get(), 8)
}
