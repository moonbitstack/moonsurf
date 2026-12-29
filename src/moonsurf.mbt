///|
/// Re-export core display and input contracts.
pub using @spec {
  type ThemeMode,
  type Cursor,
  type Viewport,
  type Modifiers,
  type PhysicalKey,
  type Key,
  type PointerButton,
  type PointerDevice,
  type PointerKind,
  type GestureKind,
  type Event,
  type RawInput,
  type UnderlineStyle,
  type CellStyle,
  type Cell,
  type CellGrid,
  type Stroke,
  type BoxShadow,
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
  type TextureSlot,
  type SurfaceHandle,
  type HostCmd,
  type Frame,
  type Refused,
  type A11yAction,
  type LiveMode,
  type A11yState,
  type A11yNode,
  type A11yTree,
  type A11yUpdate,
  type TextAffinity,
  type Caret,
  type TextSelection,
  type BidiSpan,
  type SelectionRect,
  trait App,
  trait Backend,
  trait Pass3DHook,
}

///|
/// Re-export built-in zero-I/O backends and state container.
pub using @svg {type SvgBackend, type SvgConfig}

///|
/// Re-export TTY backend and config.
pub using @tty {type TtyBackend, type TtyConfig, type InputDecoder}

///|
/// Re-export Record backend.
pub using @record {type RecordBackend, type Cassette, type CassetteStep}

///|
/// Re-export synchronous store.
pub using @store {
  type Store,
  type MemStorage,
  type HmrEnvelope,
  type HmrError,
  type Selector,
  trait Storage,
}

///|
/// Re-export unified GUI/TUI interaction, theme, layout, and program contracts.
pub using @ui {
  type NodeId,
  type NavDir,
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
  type KeyChord,
  type KeyMap,
  type WidgetKind,
  type RenderNode,
  type Node,
  type HitBox,
  type Runtime,
  type Cmd,
  type Sub,
  type Program,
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
