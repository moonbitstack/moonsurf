///|
test "tty diff_ansi emits DEC 2026 and minimal second-frame diff" {
  let vp = @spec.Viewport::new(80.0, 24.0, cols=10, rows=2)
  let tty = @tty.TtyBackend::new(vp)
  let g1 = @spec.CellGrid::new(10, 2)
  g1.put_str(0, 0, "abc")
  try! @spec.Backend::present(tty, @spec.Frame::new(vp, cells=Some(g1)))
  let first = tty.last_output()
  assert_true(first.has_prefix("\u001b[?2026h\u001b[?25l"))
  assert_true(first.contains("abc"))
  assert_true(first.has_suffix("\u001b[?25h\u001b[?2026l"))
  let g2 = @spec.CellGrid::new(10, 2)
  g2.put_str(0, 0, "abZ")
  try! @spec.Backend::present(tty, @spec.Frame::new(vp, cells=Some(g2)))
  let second = tty.last_output()
  assert_true(second.contains("Z"))
  assert_false(second.contains("abc"))
  // Identical frame emits empty string (zero flicker).
  try! @spec.Backend::present(tty, @spec.Frame::new(vp, cells=Some(g2)))
  assert_eq(tty.last_output(), "")
}

///|
test "parse_ansi_events handles arrows and SGR mouse" {
  let evs = @tty.parse_ansi_events(b"\x1b[A\x1b[<0;12;5M")
  assert_eq(evs.length(), 2)
  match evs[0] {
    KeyDown(key=Up, ..) => ()
    _ => fail("expected Up key")
  }
  match evs[1] {
    Pointer(kind=Down, x=12.0, y=5.0, button=Some(Primary), ..) => ()
    _ => fail("expected SGR mouse Down")
  }
}
