///|
/// Keyboard modifier state.
#derive(Eq, Debug)
pub(all) struct Modifiers {
  shift : Bool
  ctrl : Bool
  alt : Bool
  meta : Bool
}

///|
/// No modifiers active.
pub fn Modifiers::none() -> Modifiers {
  { shift: false, ctrl: false, alt: false, meta: false, }
}

///|
/// Construct modifier flags.
pub fn Modifiers::new(
  shift~ : Bool = false,
  ctrl~ : Bool = false,
  alt~ : Bool = false,
  meta~ : Bool = false,
) -> Modifiers {
  { shift, ctrl, alt, meta, }
}

///|
/// Hardware physical key code independent of OS keyboard layout.
#derive(Eq, Debug, Hash)
pub(all) enum PhysicalKey {
  KeyA
  KeyB
  KeyC
  KeyD
  KeyE
  KeyF
  KeyG
  KeyH
  KeyI
  KeyJ
  KeyK
  KeyL
  KeyM
  KeyN
  KeyO
  KeyP
  KeyQ
  KeyR
  KeyS
  KeyT
  KeyU
  KeyV
  KeyW
  KeyX
  KeyY
  KeyZ
  Digit0
  Digit1
  Digit2
  Digit3
  Digit4
  Digit5
  Digit6
  Digit7
  Digit8
  Digit9
  Enter
  Escape
  Tab
  Backspace
  Delete
  Insert
  Home
  End
  PageUp
  PageDown
  ArrowUp
  ArrowDown
  ArrowLeft
  ArrowRight
  F(Int32)
  Space
  ShiftLeft
  ShiftRight
  ControlLeft
  ControlRight
  AltLeft
  AltRight
  MetaLeft
  MetaRight
  Unknown(String)
}

///|
/// Logical keyboard key across browser, native window, and TTY backends.
#derive(Eq, Debug)
pub(all) enum Key {
  Char(Char)
  Enter
  Escape
  Tab
  Backspace
  Delete
  Insert
  Home
  End
  PageUp
  PageDown
  Up
  Down
  Left
  Right
  F(Int32)
  Space
  Unknown(String)
}

///|
/// Pointer button identifier.
#derive(Eq, Debug)
pub(all) enum PointerButton {
  Primary
  Secondary
  Middle
  Aux(Int32)
}

///|
/// Pointer hardware device kind.
#derive(Eq, Debug)
pub(all) enum PointerDevice {
  Mouse
  Pen
  Touch
}

///|
/// Pointer phase.
#derive(Eq, Debug)
pub(all) enum PointerKind {
  Down
  Up
  Move
  Cancel
}

///|
/// Multi-touch or trackpad gesture event kind.
#derive(Eq, Debug)
pub(all) enum GestureKind {
  Pinch(scale~ : Double)
  Pan(dx~ : Double, dy~ : Double)
  Rotate(angle~ : Double)
}

///|
/// Unified input event delivered by any moonsurf host.
#derive(Eq, Debug)
pub(all) enum Event {
  KeyDown(key~ : Key, mods~ : Modifiers, repeat~ : Bool)
  KeyUp(key~ : Key, mods~ : Modifiers)
  KeyPhysical(
    code~ : PhysicalKey,
    key~ : Key,
    mods~ : Modifiers,
    down~ : Bool,
    repeat~ : Bool,
  )
  Text(String)
  Pointer(
    kind~ : PointerKind,
    x~ : Double,
    y~ : Double,
    button~ : PointerButton?,
    mods~ : Modifiers,
  )
  PointerInput(
    pointer_id~ : Int32,
    device~ : PointerDevice,
    kind~ : PointerKind,
    x~ : Double,
    y~ : Double,
    pressure~ : Double,
    tilt_x~ : Double,
    tilt_y~ : Double,
    button~ : PointerButton?,
    mods~ : Modifiers,
  )
  Touch(
    id~ : Int32,
    kind~ : PointerKind,
    x~ : Double,
    y~ : Double,
    pressure~ : Double,
    mods~ : Modifiers,
  )
  Gesture(kind~ : GestureKind, x~ : Double, y~ : Double, mods~ : Modifiers)
  ImePreedit(text~ : String, cursor_start~ : Int32, cursor_end~ : Int32)
  ImeCommit(String)
  ImeEnabled
  ImeDisabled
  FileDrop(paths~ : Array[String], x~ : Double, y~ : Double)
  DragHover(paths~ : Array[String], x~ : Double, y~ : Double)
  DragLeave
  Wheel(dx~ : Double, dy~ : Double, x~ : Double, y~ : Double, mods~ : Modifiers)
  Resize(Viewport)
  Focus(Bool)
  ThemeChanged(ThemeMode)
  Paste(String)
  CloseRequested
  Tick(dt~ : Double)
}

///|
/// One synchronous input batch delivered to App::step.
#derive(Eq, Debug)
pub(all) struct RawInput {
  viewport : Viewport
  now : Double
  dt : Double
  events : Array[Event]
}

///|
/// Construct an input batch.
pub fn RawInput::new(
  viewport : Viewport,
  now~ : Double = 0.0,
  dt~ : Double = 0.0,
  events~ : Array[Event] = [],
) -> RawInput {
  { viewport, now, dt, events, }
}
