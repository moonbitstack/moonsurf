///|
/// Re-export core display and input contracts.
pub using @spec {
  type ThemeMode,
  type Cursor,
  type Viewport,
  type Modifiers,
  type Key,
  type PointerButton,
  type PointerKind,
  type Event,
  type RawInput,
  type CellStyle,
  type Cell,
  type CellGrid,
  type Stroke,
  type ColorStop,
  type Fill,
  type PathOp,
  type Vertex2D,
  type Align,
  type DrawCmd,
  type Role,
  type SemStyle,
  type SemanticNode,
  type Pass3D,
  type SurfaceHandle,
  type HostCmd,
  type Frame,
  type Refused,
  type A11yAction,
  type A11yState,
  type A11yNode,
  type A11yTree,
  type TextAffinity,
  type Caret,
  type TextSelection,
  type BidiSpan,
  type SelectionRect,
  trait App,
  trait Backend,
}

///|
/// Re-export built-in zero-I/O backends and state container.
pub using @svg {type SvgBackend}

///|
/// Re-export TTY backend and config.
pub using @tty {type TtyBackend, type TtyConfig}

///|
/// Re-export Record backend.
pub using @record {type RecordBackend}

///|
/// Re-export synchronous store.
pub using @store {type Store, type MemStorage, trait Storage}

///|
/// Re-export unified GUI/TUI interaction, theme, layout, and program contracts.
pub using @ui {
  type NodeId,
  type FocusRing,
  type Palette,
  type Theme,
  type EdgeInsets,
  type BorderStyle,
  type Style,
  type Phase,
  type EventKind,
  type EventCtx,
  type UiEvent,
  type Shortcut,
  type KeyMap,
  type WidgetKind,
  type RenderNode,
  type Node,
  type HitBox,
  type Runtime,
  type PixelEngine,
  type CellEngine,
  type Ui,
  trait Widget,
  trait LayoutEngine,
}

///|
/// Drive one synchronous frame from `app` onto `backend`.
pub fn[A : @spec.App, B : @spec.Backend] run_once(
  app : A,
  backend : B,
  events~ : Array[@spec.Event] = [],
  now~ : Double = 0.0,
  dt~ : Double = 0.0,
) -> @spec.Frame raise @spec.Refused {
  let raw = @spec.RawInput::new(backend.viewport(), now~, dt~, events~)
  let frame = app.step(raw)
  backend.present(frame)
  frame
}
