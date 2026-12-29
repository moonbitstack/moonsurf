// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// Parse ANSI key, Kitty `CSI u`, bracketed paste, focus, and SGR/SGR-Pixels
/// mouse byte sequences into unified moonsurf Events.
pub fn parse_ansi_events(bytes : Bytes) -> Array[@spec.Event] {
  let dec = InputDecoder::new()
  dec.feed(bytes)
}

///|
/// Streaming ANSI/Kitty/SGR input decoder that retains incomplete escape
/// sequences across chunk boundaries so lone `Escape` is never misfired.
pub struct InputDecoder {
  mut pending : Array[Byte]
}

///|
pub fn InputDecoder::new() -> InputDecoder {
  { pending: [], }
}

///|
/// Flush an incomplete trailing escape sequence as a literal `Escape` event.
pub fn InputDecoder::flush(self : InputDecoder) -> Array[@spec.Event] {
  if self.pending.is_empty() {
    return []
  }
  let out : Array[@spec.Event] = [
    @spec.Event::KeyDown(
      key=@spec.Key::Escape,
      mods=@spec.Modifiers::none(),
      repeat=false,
    ),
  ]
  self.pending = []
  out
}

///|
/// Feed a raw byte chunk and return all completely decoded events.
pub fn InputDecoder::feed(
  self : InputDecoder,
  chunk : Bytes,
) -> Array[@spec.Event] {
  for i in 0..<chunk.length() {
    self.pending.push(chunk[i])
  }
  let data = Bytes::from_array(self.pending)
  let out : Array[@spec.Event] = []
  let n = data.length()
  let mut i = 0
  while i < n {
    let b = data[i].to_int()
    if b == 0x1b {
      if i + 1 >= n {
        break
      }
      if data[i + 1].to_int() == 0x5b {
        if i + 2 >= n {
          break
        }
        let b2 = data[i + 2].to_int()
        // Focus in/out: ESC [ I / ESC [ O
        if b2 == 0x49 {
          out.push(@spec.Event::Focus(true))
          i += 3
          continue
        }
        if b2 == 0x4f {
          out.push(@spec.Event::Focus(false))
          i += 3
          continue
        }
        // SGR mouse: ESC [ < btn ; x ; y (M|m)
        if b2 == 0x3c {
          let (ev, next_i, complete) = parse_sgr_mouse(data, i + 3)
          if !complete {
            break
          }
          match ev {
            Some(e) => out.push(e)
            None => ()
          }
          i = next_i
          continue
        }
        // Bracketed paste: ESC [ 200 ~ ... ESC [ 201 ~
        if starts_with_ascii(data, i + 2, "200~") {
          let start = i + 6
          match find_ascii(data, start, "\u001b[201~") {
            Some(end_idx) => {
              let buf = StringBuilder()
              for k in start..<end_idx {
                buf.write_char(data[k].to_int().unsafe_to_char())
              }
              out.push(@spec.Event::Paste(buf.to_string()))
              i = end_idx + 6
              continue
            }
            None => break
          }
        }
        // Kitty CSI u keyboard protocol
        let (kev, knext, kcomplete) = parse_csi_u_or_arrow(data, i + 2)
        if !kcomplete {
          break
        }
        match kev {
          Some(e) => {
            out.push(e)
            i = knext
            continue
          }
          None => ()
        }
      }
      out.push(
        @spec.Event::KeyDown(
          key=@spec.Key::Escape,
          mods=@spec.Modifiers::none(),
          repeat=false,
        ),
      )
      i += 1
    } else if b == 0x0d || b == 0x0a {
      out.push(
        @spec.Event::KeyDown(
          key=@spec.Key::Enter,
          mods=@spec.Modifiers::none(),
          repeat=false,
        ),
      )
      i += 1
    } else if b == 0x09 {
      out.push(
        @spec.Event::KeyDown(
          key=@spec.Key::Tab,
          mods=@spec.Modifiers::none(),
          repeat=false,
        ),
      )
      i += 1
    } else if b == 0x7f || b == 0x08 {
      out.push(
        @spec.Event::KeyDown(
          key=@spec.Key::Backspace,
          mods=@spec.Modifiers::none(),
          repeat=false,
        ),
      )
      i += 1
    } else if b >= 0x20 && b < 0x7f {
      let ch = b.unsafe_to_char()
      let key : @spec.Key = if b == 0x20 {
        @spec.Key::Space
      } else {
        @spec.Key::Char(ch)
      }
      out.push(
        @spec.Event::KeyDown(key~, mods=@spec.Modifiers::none(), repeat=false),
      )
      i += 1
    } else {
      i += 1
    }
  }
  let rem : Array[Byte] = []
  for k in i..<n {
    rem.push(data[k])
  }
  self.pending = rem
  out
}

///|
fn starts_with_ascii(data : Bytes, pos : Int32, pat : String) -> Bool {
  if pos + pat.length() > data.length() {
    return false
  }
  for k in 0..<pat.length() {
    if data[pos + k].to_int() != pat[k].to_int() {
      return false
    }
  }
  true
}

///|
fn find_ascii(data : Bytes, start : Int32, pat : String) -> Int32? {
  let limit = data.length() - pat.length()
  let mut p = start
  while p <= limit {
    if starts_with_ascii(data, p, pat) {
      return Some(p)
    }
    p += 1
  }
  None
}

///|
fn decode_kitty_mods(raw_mod : Int32) -> @spec.Modifiers {
  let m = if raw_mod > 0 { raw_mod - 1 } else { 0 }
  @spec.Modifiers::new(
    shift=(m & 1) != 0,
    alt=(m & 2) != 0,
    ctrl=(m & 4) != 0,
    meta=(m & 8) != 0,
  )
}

///|
fn kitty_key_from_cp(cp : Int32) -> @spec.Key {
  match cp {
    13 => @spec.Key::Enter
    27 => @spec.Key::Escape
    9 => @spec.Key::Tab
    127 | 8 => @spec.Key::Backspace
    32 => @spec.Key::Space
    57348 => @spec.Key::Insert
    57349 => @spec.Key::Delete
    57350 => @spec.Key::Left
    57351 => @spec.Key::Right
    57352 => @spec.Key::Up
    57353 => @spec.Key::Down
    57354 => @spec.Key::PageUp
    57355 => @spec.Key::PageDown
    57356 => @spec.Key::Home
    57357 => @spec.Key::End
    _ =>
      if cp >= 57364 && cp <= 57375 {
        @spec.Key::F(cp - 57363)
      } else if cp >= 0x20 && cp <= 0x10ffff {
        @spec.Key::Char(cp.unsafe_to_char())
      } else {
        @spec.Key::Unknown(cp.to_string())
      }
  }
}

///|
fn parse_csi_u_or_arrow(
  data : Bytes,
  start : Int32,
) -> (@spec.Event?, Int32, Bool) {
  let n = data.length()
  let mut i = start
  let parts : Array[Array[Int32]] = [[]]
  let mut cur = 0
  let mut has_digit = false
  while i < n {
    let b = data[i].to_int()
    if b >= 0x30 && b <= 0x39 {
      cur = cur * 10 + (b - 0x30)
      has_digit = true
      i += 1
    } else if b == 0x3a {
      parts[parts.length() - 1].push(if has_digit { cur } else { 0 })
      cur = 0
      has_digit = false
      i += 1
    } else if b == 0x3b {
      parts[parts.length() - 1].push(if has_digit { cur } else { 0 })
      parts.push([])
      cur = 0
      has_digit = false
      i += 1
    } else if b == 0x75 {
      // Kitty CSI u terminator
      parts[parts.length() - 1].push(if has_digit { cur } else { 0 })
      let cp = if !parts[0].is_empty() { parts[0][0] } else { 0 }
      let mod_val = if parts.length() >= 2 && !parts[1].is_empty() {
        parts[1][0]
      } else {
        1
      }
      let ev_type = if parts.length() >= 2 && parts[1].length() >= 2 {
        parts[1][1]
      } else {
        1
      }
      let key = kitty_key_from_cp(cp)
      let mods = decode_kitty_mods(mod_val)
      let ev = if ev_type == 3 {
        @spec.Event::KeyUp(key~, mods~)
      } else {
        @spec.Event::KeyDown(key~, mods~, repeat=ev_type == 2)
      }
      return (Some(ev), i + 1, true)
    } else if b == 0x41 ||
      b == 0x42 ||
      b == 0x43 ||
      b == 0x44 ||
      b == 0x48 ||
      b == 0x46 {
      let key = match b {
        0x41 => @spec.Key::Up
        0x42 => @spec.Key::Down
        0x43 => @spec.Key::Right
        0x44 => @spec.Key::Left
        0x48 => @spec.Key::Home
        _ => @spec.Key::End
      }
      let mods = if parts.length() >= 2 && !parts[1].is_empty() {
        decode_kitty_mods(parts[1][0])
      } else if has_digit && parts.length() == 2 {
        decode_kitty_mods(cur)
      } else {
        @spec.Modifiers::none()
      }
      return (
        Some(@spec.Event::KeyDown(key~, mods~, repeat=false)),
        i + 1,
        true,
      )
    } else {
      return (None, i + 1, true)
    }
  }
  (None, i, false)
}

///|
fn parse_sgr_mouse(bytes : Bytes, start : Int32) -> (@spec.Event?, Int32, Bool) {
  let n = bytes.length()
  let mut i = start
  let nums : Array[Int32] = []
  let mut cur = 0
  let mut has_digit = false
  while i < n {
    let b = bytes[i].to_int()
    if b >= 0x30 && b <= 0x39 {
      cur = cur * 10 + (b - 0x30)
      has_digit = true
      i += 1
    } else if b == 0x3b {
      nums.push(if has_digit { cur } else { 0 })
      cur = 0
      has_digit = false
      i += 1
    } else if b == 0x4d || b == 0x6d {
      nums.push(if has_digit { cur } else { 0 })
      let pressed = b == 0x4d
      i += 1
      if nums.length() == 3 {
        let btn = nums[0]
        let x = nums[1].to_double()
        let y = nums[2].to_double()
        let mods = @spec.Modifiers::new(
          shift=(btn & 4) != 0,
          alt=(btn & 8) != 0,
          ctrl=(btn & 16) != 0,
        )
        if (btn & 64) != 0 {
          let dy = if (btn & 1) == 0 { -1.0 } else { 1.0 }
          return (Some(@spec.Event::Wheel(dx=0.0, dy~, x~, y~, mods~)), i, true)
        }
        let kind : @spec.PointerKind = if (btn & 32) != 0 {
          @spec.PointerKind::Move
        } else if pressed {
          @spec.PointerKind::Down
        } else {
          @spec.PointerKind::Up
        }
        let button : @spec.PointerButton? = match btn & 3 {
          0 => Some(@spec.PointerButton::Primary)
          1 => Some(@spec.PointerButton::Middle)
          2 => Some(@spec.PointerButton::Secondary)
          _ => None
        }
        return (
          Some(@spec.Event::Pointer(kind~, x~, y~, button~, mods~)),
          i,
          true,
        )
      }
      return (None, i, true)
    } else {
      return (None, i + 1, true)
    }
  }
  (None, i, false)
}
