///|
/// Quantize a Double to 1/64 logical units for deterministic cross-target snapshots.
fn q64(v : Double) -> String {
  let n = (v * 64.0).round().to_int()
  let whole = n / 64
  let frac = (n % 64).abs()
  if frac == 0 {
    whole.to_string()
  } else {
    whole.to_string() + "+" + frac.to_string() + "/64"
  }
}

///|
fn col_str(c : @moonrgba.Color) -> String {
  let (r, g, b) = c.rgb8()
  let a = (c.alpha * 100.0).round().to_int()
  "rgba(" +
  r.to_string() +
  "," +
  g.to_string() +
  "," +
  b.to_string() +
  "," +
  a.to_string() +
  "%)"
}

///|
/// Produce a deterministic, backend-independent text snapshot of a Frame.
pub fn snapshot(frame : @spec.Frame) -> String {
  let buf = StringBuilder()
  buf.write_string(
    "viewport " +
    q64(frame.viewport.width) +
    "x" +
    q64(frame.viewport.height) +
    " @" +
    q64(frame.viewport.dpr) +
    " cells=" +
    frame.viewport.cols.to_string() +
    "x" +
    frame.viewport.rows.to_string() +
    " bg=" +
    col_str(frame.background) +
    "\n",
  )
  for node in frame.semantic {
    dump_node(node, 0, buf)
  }
  for cmd in frame.draw {
    dump_cmd(cmd, buf)
  }
  match frame.cells {
    Some(g) => {
      buf.write_string(
        "cells " + g.cols.to_string() + "x" + g.rows.to_string() + "\n",
      )
      for r in 0..<g.rows {
        let row = StringBuilder()
        let mut non_blank = false
        for c in 0..<g.cols {
          match g.get(c, r) {
            Some(cell) => {
              if cell.glyph != " " {
                non_blank = true
              }
              row.write_string(cell.glyph)
            }
            None => ()
          }
        }
        if non_blank {
          buf.write_string(
            "  r" + r.to_string() + ": |" + row.to_string() + "|\n",
          )
        }
      }
    }
    None => ()
  }
  for p in frame.passes_3d {
    buf.write_string(
      "pass3d " +
      p.id +
      " scene=" +
      p.scene_tag +
      " rect=" +
      q64(p.viewport.origin.x.to_double()) +
      "," +
      q64(p.viewport.origin.y.to_double()) +
      "," +
      q64(p.viewport.size.x.to_double()) +
      "," +
      q64(p.viewport.size.y.to_double()) +
      "\n",
    )
  }
  match frame.ime_cursor_rect {
    Some(r) =>
      buf.write_string(
        "ime_rect " +
        q64(r.origin.x.to_double()) +
        "," +
        q64(r.origin.y.to_double()) +
        "," +
        q64(r.size.x.to_double()) +
        "," +
        q64(r.size.y.to_double()) +
        "\n",
      )
    None => ()
  }
  for cmd in frame.host_cmds {
    buf.write_string("host_cmd " + host_cmd_str(cmd) + "\n")
  }
  buf.to_string()
}

///|
fn host_cmd_str(cmd : @spec.HostCmd) -> String {
  match cmd {
    CopyText(s) => "copy(\"" + s + "\")"
    ReadClipboard => "read_clipboard"
    WriteClipboardImage(mime~, ..) => "copy_image(\"" + mime + "\")"
    OpenUrl(u) => "open(\"" + u + "\")"
    SetTitle(t) => "title(\"" + t + "\")"
    SetCursor(_) => "cursor"
    SetImeAllowed(ok) => "ime_allowed(" + ok.to_string() + ")"
    SetImeRect(_) => "ime_rect"
    SetFullscreen(ok) => "fullscreen(" + ok.to_string() + ")"
    SetMaximized(ok) => "maximized(" + ok.to_string() + ")"
    Announce(s) => "announce(\"" + s + "\")"
    RequestRedraw => "redraw"
    CloseWindow => "close"
  }
}

///|
fn dump_node(
  n : @spec.SemanticNode,
  depth : Int32,
  buf : StringBuilder,
) -> Unit {
  for _ in 0..<depth {
    buf.write_string("  ")
  }
  buf.write_string(
    "node " +
    n.id +
    " [" +
    q64(n.bounds.origin.x.to_double()) +
    "," +
    q64(n.bounds.origin.y.to_double()) +
    "," +
    q64(n.bounds.size.x.to_double()) +
    "," +
    q64(n.bounds.size.y.to_double()) +
    "] label=" +
    n.label +
    " value=" +
    n.value +
    "\n",
  )
  for c in n.children {
    dump_node(c, depth + 1, buf)
  }
}

///|
fn dump_cmd(cmd : @spec.DrawCmd, buf : StringBuilder) -> Unit {
  match cmd {
    Rect(rect~, radius~, fill~, stroke~) =>
      buf.write_string(
        "draw rect " +
        q64(rect.origin.x.to_double()) +
        "," +
        q64(rect.origin.y.to_double()) +
        "," +
        q64(rect.size.x.to_double()) +
        "," +
        q64(rect.size.y.to_double()) +
        " r=" +
        q64(radius) +
        " fill=" +
        fill_str(fill) +
        " stroke=" +
        stroke_str(stroke) +
        "\n",
      )
    Circle(cx~, cy~, r~, fill~, stroke~) =>
      buf.write_string(
        "draw circle " +
        q64(cx) +
        "," +
        q64(cy) +
        " r=" +
        q64(r) +
        " fill=" +
        fill_str(fill) +
        " stroke=" +
        stroke_str(stroke) +
        "\n",
      )
    Path(ops~, fill~, stroke~) =>
      buf.write_string(
        "draw path ops=" +
        ops.length().to_string() +
        " fill=" +
        fill_str(fill) +
        " stroke=" +
        stroke_str(stroke) +
        "\n",
      )
    TextRun(x~, y~, text~, size~, ..) =>
      buf.write_string(
        "draw text " +
        q64(x) +
        "," +
        q64(y) +
        " size=" +
        q64(size) +
        " \"" +
        text +
        "\"\n",
      )
    Image(id~, opacity~, ..) =>
      buf.write_string("draw image " + id + " alpha=" + q64(opacity) + "\n")
    Mesh2D(vertices~, indices~) =>
      buf.write_string(
        "draw mesh v=" +
        vertices.length().to_string() +
        " i=" +
        indices.length().to_string() +
        "\n",
      )
    Cells(grid~, ..) =>
      buf.write_string(
        "draw cells " +
        grid.cols.to_string() +
        "x" +
        grid.rows.to_string() +
        "\n",
      )
    Retained(id~, digest~, cmds~) =>
      buf.write_string(
        "retained " +
        id +
        " digest=" +
        digest.to_string() +
        " cmds=" +
        cmds.length().to_string() +
        "\n",
      )
    Shadow(rect~, radius~, ..) =>
      buf.write_string(
        "shadow " +
        q64(rect.origin.x.to_double()) +
        "," +
        q64(rect.origin.y.to_double()) +
        " r=" +
        q64(radius) +
        "\n",
      )
    PushClip(r) =>
      buf.write_string(
        "push_clip " +
        q64(r.origin.x.to_double()) +
        "," +
        q64(r.origin.y.to_double()) +
        "\n",
      )
    PopClip => buf.write_string("pop_clip\n")
    PushTransform(_) => buf.write_string("push_transform\n")
    PopTransform => buf.write_string("pop_transform\n")
    PushOpacity(a) => buf.write_string("push_opacity " + q64(a) + "\n")
    PopOpacity => buf.write_string("pop_opacity\n")
  }
}

///|
fn fill_str(f : @spec.Fill?) -> String {
  match f {
    None => "none"
    Some(Solid(c)) => col_str(c)
    Some(LinearGradient(stops~, ..)) =>
      "grad(" + stops.length().to_string() + ")"
    Some(RadialGradient(stops~, ..)) =>
      "rgrad(" + stops.length().to_string() + ")"
  }
}

///|
fn stroke_str(s : @spec.Stroke?) -> String {
  match s {
    None => "none"
    Some(st) => col_str(st.color) + "@" + q64(st.width)
  }
}

///|
/// Line-by-line structural diff between two snapshots.
pub fn diff(a : String, b : String) -> Array[String] {
  let la = a.split("\n").map(fn(v) { v.to_owned() }).collect()
  let lb = b.split("\n").map(fn(v) { v.to_owned() }).collect()
  let n = if la.length() > lb.length() { la.length() } else { lb.length() }
  let out : Array[String] = []
  for i in 0..<n {
    let sa = if i < la.length() { la[i] } else { "<eof>" }
    let sb = if i < lb.length() { lb[i] } else { "<eof>" }
    if sa != sb {
      out.push("L" + (i + 1).to_string() + ": - " + sa + " | + " + sb)
    }
  }
  out
}

///|
/// In-memory recording backend implementing @spec.Backend.
pub struct RecordBackend {
  vp : @spec.Viewport
  snapshots : Array[String]
}

///|
/// Create a RecordBackend with the given viewport.
pub fn RecordBackend::new(vp : @spec.Viewport) -> RecordBackend {
  { vp, snapshots: [], }
}

///|
/// Return the last recorded snapshot, if any.
pub fn RecordBackend::last(self : RecordBackend) -> String? {
  let len = self.snapshots.length()
  if len == 0 {
    None
  } else {
    Some(self.snapshots[len - 1])
  }
}

///|
/// Return all recorded snapshots.
pub fn RecordBackend::all(self : RecordBackend) -> Array[String] {
  self.snapshots
}

///|
pub impl @spec.Backend for RecordBackend with fn name(_) {
  "record"
}

///|
pub impl @spec.Backend for RecordBackend with fn viewport(self) {
  self.vp
}

///|
pub impl @spec.Backend for RecordBackend with fn present(self, frame) {
  self.snapshots.push(snapshot(frame))
}
