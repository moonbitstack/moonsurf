// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
test "focus ring modal trap and spatial nav" {
  let ring = @ui.FocusRing::new()
  let a = @ui.NodeId::new("a")
  let b = @ui.NodeId::new("b")
  let m1 = @ui.NodeId::new("m1")
  let m2 = @ui.NodeId::new("m2")
  ring.set_order([a, b, m1, m2])
  ignore(ring.focus(b))
  ring.push_trap([m1, m2])
  assert_true(ring.is_trapped())
  assert_eq(ring.current(), Some(m1))
  ignore(ring.next())
  assert_eq(ring.current(), Some(m2))
  ignore(ring.next())
  assert_eq(ring.current(), Some(m1))
  assert_eq(ring.pop_trap(), Some(b))
  assert_false(ring.is_trapped())

  let boxes : Array[@ui.HitBox] = [
    {
      id: a,
      bounds: @moonmath.Rect::from_xywh(0.0, 0.0, 40.0, 20.0),
      focusable: true,
      disabled: false,
    },
    {
      id: b,
      bounds: @moonmath.Rect::from_xywh(80.0, 0.0, 40.0, 20.0),
      focusable: true,
      disabled: false,
    },
    {
      id: m1,
      bounds: @moonmath.Rect::from_xywh(0.0, 60.0, 40.0, 20.0),
      focusable: true,
      disabled: false,
    },
  ]
  ignore(ring.focus(a))
  ignore(ring.move_spatial(@ui.Right, boxes[:]))
  assert_eq(ring.current(), Some(b))
  ignore(ring.move_spatial(@ui.Left, boxes[:]))
  assert_eq(ring.current(), Some(a))
  ignore(ring.move_spatial(@ui.Down, boxes[:]))
  assert_eq(ring.current(), Some(m1))
}

///|
test "keymap multi-key chord and timeout" {
  let km : @ui.KeyMap[String] = @ui.KeyMap::new()
  let ctrl = @spec.Modifiers::new(ctrl=true)
  let chord = @ui.KeyChord::new(
    [
      @ui.Shortcut::new(@spec.Key::Char('k'), mods=ctrl),
      @ui.Shortcut::new(@spec.Key::Char('s'), mods=ctrl),
    ],
    timeout_ms=500.0,
  )
  ignore(km.bind_chord(chord, "save_chord"))
  assert_eq(km.match_key(@spec.Key::Char('k'), ctrl, now_ms=100.0), None)
  assert_eq(
    km.match_key(@spec.Key::Char('s'), ctrl, now_ms=200.0),
    Some("save_chord"),
  )
  assert_eq(km.match_key(@spec.Key::Char('k'), ctrl, now_ms=100.0), None)
  assert_eq(
    km.match_key(
      @spec.Key::Char('s'),
      ctrl,
      now_ms=2500.0,
      chord_timeout_ms=500.0,
    ),
    None,
  )
}

///|
test "elm program cmd/sub functor laws and host cmd emission" {
  let c : @ui.Cmd[Int32] = @ui.Cmd::batch([
    @ui.Cmd::of_msg(2),
    @ui.Cmd::of_msg(5),
  ])
  let f = fn(x : Int32) { x * 3 }
  let g = fn(x : Int32) { x + 1 }
  assert_eq(
    c.map(f).map(g).to_messages(),
    c.map(fn(x) { g(f(x)) }).to_messages(),
  )

  let s : @ui.Sub[Int32] = @ui.Sub::batch([
    @ui.Sub::every_ms(16.0, fn(_) { 1 }),
    @ui.Sub::on_key(fn(_, _) { Some(2) }),
  ])
  assert_eq(s.leaf_count(), 2)
  assert_eq(s.map(fn(x) { x * 10 }).leaf_count(), 2)

  let prog : @ui.Program[Int32, Int32] = @ui.Program::new(
    (
      0,
      @ui.Cmd::batch([
        @ui.Cmd::of_msg(3),
        @ui.Cmd::host(@spec.HostCmd::SetTitle("Hi")),
      ]),
    ),
    fn(m, msg) { (m + msg, @ui.Cmd::none()) },
    fn(m) { @ui.text("cnt", m.to_string()) },
    subscriptions=fn(_) { @ui.Sub::every_ms(100.0, fn(_) { 2 }) },
    engine=@ui.PixelEngine::new(measure_text=fn(s, sz) {
      s.length().to_double() * sz * 0.6
    }),
  )
  assert_eq(prog.model(), 3)
  let frame = @spec.App::step(
    prog,
    @spec.RawInput::new(@spec.Viewport::new(320.0, 200.0), events=[
      @spec.Event::Tick(dt=0.1),
    ]),
  )
  assert_eq(prog.model(), 5)
  assert_eq(frame.host_cmds.length(), 1)
}
