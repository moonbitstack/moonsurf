// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
test "kitty csi u, bracketed paste, focus, and streaming decoder" {
  let dec = @tty.InputDecoder::new()
  let ev1 = dec.feed(b"\x1b[97;")
  assert_eq(ev1.length(), 0)
  let ev2 = dec.feed(b"5u")
  assert_eq(ev2.length(), 1)
  match ev2[0] {
    @spec.KeyDown(key=@spec.Key::Char('a'), mods~, repeat=false) =>
      assert_true(mods.ctrl)
    _ => fail("expected Ctrl+a")
  }
  let rel = @tty.parse_ansi_events(b"\x1b[97;1:3u")
  assert_eq(rel.length(), 1)
  match rel[0] {
    @spec.KeyUp(key=@spec.Key::Char('a'), ..) => ()
    _ => fail("expected KeyUp")
  }
  let paste = @tty.parse_ansi_events(b"\x1b[200~hello\x1b[201~\x1b[I\x1b[O")
  assert_eq(paste.length(), 3)
  assert_eq(paste[0], @spec.Event::Paste("hello"))
  assert_eq(paste[1], @spec.Event::Focus(true))
  assert_eq(paste[2], @spec.Event::Focus(false))
}

///|
test "tty image encoders: kitty <= 4096B, sixel, half-block" {
  let rgba = Bytes::make(64 * 16 * 4, b'\xff')
  let frames = @tty.encode_kitty_graphics(rgba, 64, 16)
  assert_true(frames.length() >= 1)
  for f in frames {
    assert_true(f.length() <= 4096)
    assert_true(f.contains("\u001b_G"))
  }
  let six = @tty.encode_sixel(rgba, 16, 12)
  assert_true(six.has_prefix("\u001bPq"))
  assert_true(six.has_suffix("\u001b\\"))
  let hb = @tty.encode_half_block(rgba, 4, 4)
  assert_true(hb.contains("▀"))
}
