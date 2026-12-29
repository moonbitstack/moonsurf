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
  let mut active_link : String? = None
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
        if active_link != cell.style.link {
          if active_link is Some(_) {
            body.write_string("\u001b]8;;\u001b\\")
          }
          match cell.style.link {
            Some(url) => body.write_string("\u001b]8;;" + url + "\u001b\\")
            None => ()
          }
          active_link = cell.style.link
        }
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
  if active_link is Some(_) {
    body.write_string("\u001b]8;;\u001b\\")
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
  match s.underline_style {
    Single => buf.write_string(";4")
    Double => buf.write_string(";4:2")
    Wavy => buf.write_string(";4:3")
    Dotted => buf.write_string(";4:4")
    None => if s.underline { buf.write_string(";4") }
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
