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
/// Pointer phase.
#derive(Eq, Debug)
pub(all) enum PointerKind {
  Down
  Up
  Move
  Cancel
}

///|
/// Unified input event delivered by any moonsurf host.
#derive(Eq, Debug)
pub(all) enum Event {
  KeyDown(key~ : Key, mods~ : Modifiers, repeat~ : Bool)
  KeyUp(key~ : Key, mods~ : Modifiers)
  Text(String)
  Pointer(
    kind~ : PointerKind,
    x~ : Double,
    y~ : Double,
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
  ImePreedit(text~ : String, cursor_start~ : Int32, cursor_end~ : Int32)
  ImeCommit(String)
  FileDrop(paths~ : Array[String], x~ : Double, y~ : Double)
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
