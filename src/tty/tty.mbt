///|
/// Terminal emission options.
#derive(Eq, Debug)
pub(all) struct TtyConfig {
  truecolor : Bool
  sync_output : Bool
}

///|
/// Default terminal configuration: 24-bit color + DEC 2026 synchronized output.
pub fn TtyConfig::default() -> TtyConfig {
  { truecolor: true, sync_output: true, }
}

///|
/// Emit minimal ANSI escape sequences transforming `prev` into `next`.
/// Returns `""` when no cells changed to prevent idle-frame flicker.
pub fn diff_ansi(
  prev : @spec.CellGrid?,
  next : @spec.CellGrid,
  cfg~ : TtyConfig = TtyConfig::default(),
) -> String {
  let body = StringBuilder()
  let mut cur_style : @spec.CellStyle? = None
  let mut last_row = -1
  let mut last_col = -1
  let mut has_diff = false
  for r in 0..<next.rows {
    for c in 0..<next.cols {
      let cell = match next.get(c, r) {
        Some(v) => v
        None => continue
      }
      if cell.width == 0 {
        continue
      }
      let changed = match prev {
        None => true
        Some(p) =>
          match p.get(c, r) {
            Some(old) => old != cell
            None => true
          }
      }
      if !changed {
        continue
      }
      has_diff = true
      if r != last_row || c != last_col + 1 {
        body.write_string(
          "\u001b[" + (r + 1).to_string() + ";" + (c + 1).to_string() + "H",
        )
      }
      let need_sgr = match cur_style {
        None => true
        Some(s) => s != cell.style
      }
      if need_sgr {
        write_sgr(body, cell.style, cfg.truecolor)
        cur_style = Some(cell.style)
      }
      body.write_string(cell.glyph)
      last_row = r
      last_col = c
    }
  }
  if !has_diff {
    return ""
  }
  if cur_style is Some(_) {
    body.write_string("\u001b[0m")
  }
  if !cfg.sync_output {
    return body.to_string()
  }
  let buf = StringBuilder()
  buf.write_string("\u001b[?2026h\u001b[?25l")
  buf.write_string(body.to_string())
  buf.write_string("\u001b[?25h\u001b[?2026l")
  buf.to_string()
}

///|
fn write_sgr(
  buf : StringBuilder,
  s : @spec.CellStyle,
  truecolor : Bool,
) -> Unit {
  buf.write_string("\u001b[0")
  if s.bold {
    buf.write_string(";1")
  }
  if s.dim {
    buf.write_string(";2")
  }
  if s.italic {
    buf.write_string(";3")
  }
  if s.underline {
    buf.write_string(";4")
  }
  if s.inverse {
    buf.write_string(";7")
  }
  match s.fg {
    Some(c) =>
      if truecolor {
        let (r, g, b) = c.rgb8()
        buf.write_string(
          ";38;2;" + r.to_string() + ";" + g.to_string() + ";" + b.to_string(),
        )
      } else {
        let idx = c.to_ansi256().code()
        buf.write_string(";38;5;" + idx.to_string())
      }
    None => ()
  }
  match s.bg {
    Some(c) =>
      if truecolor {
        let (r, g, b) = c.rgb8()
        buf.write_string(
          ";48;2;" + r.to_string() + ";" + g.to_string() + ";" + b.to_string(),
        )
      } else {
        let idx = c.to_ansi256().code()
        buf.write_string(";48;5;" + idx.to_string())
      }
    None => ()
  }
  buf.write_string("m")
}

///|
/// Parse ANSI key and SGR-mouse byte sequences into unified moonsurf Events.
pub fn parse_ansi_events(bytes : Bytes) -> Array[@spec.Event] {
  let out : Array[@spec.Event] = []
  let n = bytes.length()
  let mut i = 0
  while i < n {
    let b = bytes[i].to_int()
    if b == 0x1b {
      if i + 1 < n && bytes[i + 1].to_int() == 0x5b {
        // CSI sequence
        if i + 2 < n && bytes[i + 2].to_int() == 0x3c {
          // SGR mouse: ESC [ < btn ; x ; y (M|m)
          let (ev, next_i) = parse_sgr_mouse(bytes, i + 3)
          match ev {
            Some(e) => out.push(e)
            None => ()
          }
          i = next_i
          continue
        }
        if i + 2 < n {
          let code = bytes[i + 2].to_int()
          let key : @spec.Key? = match code {
            0x41 => Some(@spec.Key::Up)
            0x42 => Some(@spec.Key::Down)
            0x43 => Some(@spec.Key::Right)
            0x44 => Some(@spec.Key::Left)
            0x48 => Some(@spec.Key::Home)
            0x46 => Some(@spec.Key::End)
            _ => None
          }
          match key {
            Some(k) => {
              out.push(
                @spec.Event::KeyDown(
                  key=k,
                  mods=@spec.Modifiers::none(),
                  repeat=false,
                ),
              )
              i += 3
              continue
            }
            None => ()
          }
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
      let ch = Int32::unsafe_to_char(b)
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
  out
}

///|
fn parse_sgr_mouse(bytes : Bytes, start : Int32) -> (@spec.Event?, Int32) {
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
          return (Some(@spec.Event::Wheel(dx=0.0, dy~, x~, y~, mods~)), i)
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
        return (Some(@spec.Event::Pointer(kind~, x~, y~, button~, mods~)), i)
      }
      return (None, i)
    } else {
      return (None, i + 1)
    }
  }
  (None, i)
}

///|
/// Zero-I/O TTY backend producing differential ANSI frames.
pub struct TtyBackend {
  vp : @spec.Viewport
  cfg : TtyConfig
  mut prev : @spec.CellGrid?
  mut last_ansi : String
}

///|
/// Create a TtyBackend.
pub fn TtyBackend::new(
  vp : @spec.Viewport,
  cfg~ : TtyConfig = TtyConfig::default(),
) -> TtyBackend {
  { vp, cfg, prev: None, last_ansi: "", }
}

///|
/// Return the ANSI sequence emitted by the last `present` call.
pub fn TtyBackend::last_output(self : TtyBackend) -> String {
  self.last_ansi
}

///|
pub impl @spec.Backend for TtyBackend with fn name(_) {
  "tty"
}

///|
pub impl @spec.Backend for TtyBackend with fn viewport(self) {
  self.vp
}

///|
pub impl @spec.Backend for TtyBackend with fn present(self, frame) {
  let grid = @lower.draw_to_cells(frame)
  self.last_ansi = diff_ansi(self.prev, grid, cfg=self.cfg)
  self.prev = Some(grid)
}
