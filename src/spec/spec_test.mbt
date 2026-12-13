///|
test "cell grid put_str and diff" {
  let g1 = @spec.CellGrid::new(10, 3)
  let g2 = @spec.CellGrid::new(10, 3)
  g2.put_str(2, 1, "hi")
  let d = g2.diff(g1)
  assert_eq(d.length(), 2)
  assert_eq(d[0].0, 2)
  assert_eq(d[0].1, 1)
  assert_eq(d[0].2.glyph, "h")
  assert_eq(d[1].2.glyph, "i")
}

///|
test "frame and viewport defaults" {
  let vp = @spec.Viewport::new(800.0, 600.0, cols=80, rows=24)
  let f = @spec.Frame::new(vp, title=Some("demo"))
  assert_eq(f.viewport.cols, 80)
  assert_eq(f.title, Some("demo"))
  assert_eq(f.semantic.length(), 0)
  assert_eq(f.draw.length(), 0)
  assert_true(f.ime_cursor_rect is None)
  assert_eq(f.host_cmds.length(), 0)
}

///|
test "SurfaceHandle covers four native desktop platforms plus web and headless" {
  let native_handles : Array[@spec.SurfaceHandle] = [
    @spec.Win32(hinstance=1UL, hwnd=2UL),
    @spec.AppKit(ns_view=3UL),
    @spec.X11(display=4UL, window=5UL),
    @spec.Wayland(display=6UL, surface=7UL),
  ]
  for h in native_handles {
    assert_true(h.is_native_desktop())
    assert_true(!h.to_string().is_empty())
  }
  assert_false(@spec.WebCanvas(selector="#app").is_native_desktop())
  assert_false(@spec.Headless.is_native_desktop())
}
