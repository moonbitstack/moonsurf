///|
/// Error raised when a frame or backend operation cannot be fulfilled.
#derive(Eq, Debug)
pub(all) suberror Refused {
  Unsupported(String)
  InvalidFrame(String)
  BackendFailure(String)
}

///|
/// Three-tier display frame produced by any moonsurf App.
#derive(Debug)
pub(all) struct Frame {
  viewport : Viewport
  background : @moonrgba.Color
  cursor : Cursor
  title : String?
  semantic : Array[SemanticNode]
  draw : Array[DrawCmd]
  cells : CellGrid?
  passes_3d : Array[Pass3D]
  ime_cursor_rect : @moonmath.Rect?
  host_cmds : Array[HostCmd]
}

///|
/// Construct an empty Frame.
pub fn Frame::new(
  viewport : Viewport,
  background~ : @moonrgba.Color = @moonrgba.Color::black(),
  cursor~ : Cursor = Default,
  title~ : String? = None,
  semantic~ : Array[SemanticNode] = [],
  draw~ : Array[DrawCmd] = [],
  cells~ : CellGrid? = None,
  passes_3d~ : Array[Pass3D] = [],
  ime_cursor_rect~ : @moonmath.Rect? = None,
  host_cmds~ : Array[HostCmd] = [],
) -> Frame {
  {
    viewport,
    background,
    cursor,
    title,
    semantic,
    draw,
    cells,
    passes_3d,
    ime_cursor_rect,
    host_cmds,
  }
}

///|
/// Application contract: takes synchronous RawInput and returns a Frame.
pub(open) trait App {
  fn step(Self, RawInput) -> Frame
}

///|
/// Display backend contract implemented by SVG, TTY, Record, Canvas, DOM, and GPU hosts.
pub(open) trait Backend {
  fn name(Self) -> String
  fn viewport(Self) -> Viewport
  fn present(Self, Frame) -> Unit raise Refused
}
