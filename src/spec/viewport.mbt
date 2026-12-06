///|
/// Theme polarity reported by the host environment.
#derive(Eq, Debug)
pub(all) enum ThemeMode {
  Light
  Dark
  HighContrast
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
/// Construct a viewport with sensible defaults.
pub fn Viewport::new(
  width : Double,
  height : Double,
  dpr~ : Double = 1.0,
  cols~ : Int32 = 80,
  rows~ : Int32 = 24,
  theme~ : ThemeMode = Light,
  focused~ : Bool = true,
) -> Viewport {
  { width, height, dpr, cols, rows, theme, focused, }
}
