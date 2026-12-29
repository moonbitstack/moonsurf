// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
struct CountApp {
  mut count : Int32
}

///|
impl @spec.App for CountApp with fn step(self, raw) {
  for ev in raw.events {
    match ev {
      @spec.KeyDown(key=@spec.Key::Char('+'), ..) => self.count += 1
      _ => ()
    }
  }
  @spec.Frame::new(raw.viewport, semantic=[
    @spec.SemanticNode::new(
      "cnt",
      @spec.Text,
      @moonmath.Rect::from_xywh(0.0, 0.0, 100.0, 20.0),
      label=self.count.to_string(),
    ),
  ])
}

///|
test "record and replay cassette byte-for-byte" {
  let vp = @spec.Viewport::new(320.0, 200.0)
  let plus = @spec.Event::KeyDown(
    key=@spec.Key::Char('+'),
    mods=@spec.Modifiers::none(),
    repeat=false,
  )
  let inputs = [
    @spec.RawInput::new(vp),
    @spec.RawInput::new(vp, events=[plus]),
    @spec.RawInput::new(vp, events=[plus, plus]),
  ]
  let a1 : CountApp = { count: 0, }
  let cas = @record.record_cassette(a1, vp, inputs)
  assert_eq(cas.steps.length(), 3)

  let a2 : CountApp = { count: 0, }
  assert_eq(@record.replay_cassette(a2, cas).length(), 0)

  let bad : CountApp = { count: 99, }
  assert_true(@record.replay_cassette(bad, cas).length() > 0)
}
