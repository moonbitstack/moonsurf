///|
/// Four-state theme polarity requested or reported by the host environment.
#derive(Eq, Debug)
pub(all) enum ThemeMode {
  System
  Light
  Dark
  Scheduled(light_hour~ : Int32, dark_hour~ : Int32)
  HighContrast
}

///|
/// Resolve whether dark mode is active given system polarity and local hour `[0, 24)`.
pub fn ThemeMode::is_dark(
  self : ThemeMode,
  system_dark~ : Bool = false,
  hour~ : Int32 = 12,
) -> Bool {
  match self {
    System => system_dark
    Light => false
    Dark | HighContrast => true
    Scheduled(light_hour~, dark_hour~) =>
      if light_hour < dark_hour {
        hour < light_hour || hour >= dark_hour
      } else {
        hour >= dark_hour && hour < light_hour
      }
  }
}

///|
/// Pointer cursor hint requested by an application.
#derive(Eq, Debug)
pub(all) enum Cursor {
  Default
  Pointer
  Text
  Crosshair
  Move
  Grab
  ResizeH
  ResizeV
  NotAllowed
  Hidden
}

///|
/// Logical surface geometry and host display metrics.
#derive(Eq, Debug)
pub(all) struct Viewport {
  width : Double
  height : Double
  dpr : Double
  cols : Int32
  rows : Int32
  theme : ThemeMode
  focused : Bool
}

///|
/// Construct a viewport with sensible defaults (`System` theme first).
pub fn Viewport::new(
  width : Double,
  height : Double,
  dpr~ : Double = 1.0,
  cols~ : Int32 = 80,
  rows~ : Int32 = 24,
  theme~ : ThemeMode = System,
  focused~ : Bool = true,
) -> Viewport {
  { width, height, dpr, cols, rows, theme, focused, }
}
