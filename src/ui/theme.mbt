///|
/// Unified semantic color palette shared by pixel and cell-grid kernels.
pub(all) struct Palette {
  bg : @moonrgba.Color
  surface : @moonrgba.Color
  surface_alt : @moonrgba.Color
  border : @moonrgba.Color
  text : @moonrgba.Color
  muted : @moonrgba.Color
  accent : @moonrgba.Color
  accent_fg : @moonrgba.Color
  success : @moonrgba.Color
  warning : @moonrgba.Color
  danger : @moonrgba.Color
  focus_ring : @moonrgba.Color
}

///|
pub fn Palette::light() -> Palette {
  {
    bg: @moonrgba.Color::rgb(245, 246, 250),
    surface: @moonrgba.Color::rgb(255, 255, 255),
    surface_alt: @moonrgba.Color::rgb(236, 240, 246),
    border: @moonrgba.Color::rgb(203, 213, 225),
    text: @moonrgba.Color::rgb(15, 23, 42),
    muted: @moonrgba.Color::rgb(100, 116, 139),
    accent: @moonrgba.Color::rgb(37, 99, 235),
    accent_fg: @moonrgba.Color::rgb(255, 255, 255),
    success: @moonrgba.Color::rgb(22, 163, 74),
    warning: @moonrgba.Color::rgb(217, 119, 6),
    danger: @moonrgba.Color::rgb(220, 38, 38),
    focus_ring: @moonrgba.Color::rgb(59, 130, 246),
  }
}

///|
pub fn Palette::dark() -> Palette {
  {
    bg: @moonrgba.Color::rgb(15, 23, 42),
    surface: @moonrgba.Color::rgb(30, 41, 59),
    surface_alt: @moonrgba.Color::rgb(51, 65, 85),
    border: @moonrgba.Color::rgb(71, 85, 105),
    text: @moonrgba.Color::rgb(241, 245, 249),
    muted: @moonrgba.Color::rgb(148, 163, 184),
    accent: @moonrgba.Color::rgb(56, 189, 248),
    accent_fg: @moonrgba.Color::rgb(15, 23, 42),
    success: @moonrgba.Color::rgb(74, 222, 128),
    warning: @moonrgba.Color::rgb(251, 191, 36),
    danger: @moonrgba.Color::rgb(248, 113, 113),
    focus_ring: @moonrgba.Color::rgb(96, 165, 250),
  }
}

///|
/// Four-state theme configuration (`System` / `Light` / `Dark` / `Scheduled`).
pub(all) struct Theme {
  mode : @spec.ThemeMode
  light : Palette
  dark : Palette
}

///|
pub fn Theme::default(mode~ : @spec.ThemeMode = @spec.System) -> Theme {
  { mode, light: Palette::light(), dark: Palette::dark(), }
}

///|
pub fn Theme::resolve(
  self : Theme,
  system_dark~ : Bool = false,
  hour~ : Int32 = 12,
) -> Palette {
  if self.mode.is_dark(system_dark~, hour~) {
    self.dark
  } else {
    self.light
  }
}

///|
#derive(Eq, Debug)
pub(all) struct EdgeInsets {
  top : Double
  right : Double
  bottom : Double
  left : Double
}

///|
pub fn EdgeInsets::zero() -> EdgeInsets {
  { top: 0.0, right: 0.0, bottom: 0.0, left: 0.0, }
}

///|
pub fn EdgeInsets::all(v : Double) -> EdgeInsets {
  { top: v, right: v, bottom: v, left: v, }
}

///|
pub fn EdgeInsets::xy(x : Double, y : Double) -> EdgeInsets {
  { top: y, right: x, bottom: y, left: x, }
}

///|
#derive(Eq, Debug)
pub(all) enum BorderStyle {
  None
  Solid
  Rounded
  Double
  Heavy
  Dashed
}

///|
/// Unified style token interpreted in `px` by pixel engines and in `cell` units
/// by terminal cell-grid engines.
pub(all) struct Style {
  bg : @moonrgba.Color?
  fg : @moonrgba.Color?
  border_color : @moonrgba.Color?
  border : BorderStyle
  padding : EdgeInsets
  gap : Double
  radius : Double
  width : Double?
  height : Double?
  align : @spec.Align
  bold : Bool
  dim : Bool
}

///|
pub fn Style::default() -> Style {
  {
    bg: None,
    fg: None,
    border_color: None,
    border: None,
    padding: EdgeInsets::zero(),
    gap: 8.0,
    radius: 6.0,
    width: None,
    height: None,
    align: @spec.Start,
    bold: false,
    dim: false,
  }
}

///|
pub fn Style::with_bg(self : Style, c : @moonrgba.Color) -> Style {
  { ..self, bg: Some(c), }
}

///|
pub fn Style::with_fg(self : Style, c : @moonrgba.Color) -> Style {
  { ..self, fg: Some(c), }
}

///|
pub fn Style::with_border(
  self : Style,
  border : BorderStyle,
  color~ : @moonrgba.Color? = None,
) -> Style {
  { ..self, border, border_color: color, }
}

///|
pub fn Style::with_padding(self : Style, padding : EdgeInsets) -> Style {
  { ..self, padding, }
}

///|
pub fn Style::with_gap(self : Style, gap : Double) -> Style {
  { ..self, gap, }
}

///|
pub fn Style::with_radius(self : Style, radius : Double) -> Style {
  { ..self, radius, }
}

///|
pub fn Style::with_size(
  self : Style,
  width~ : Double? = None,
  height~ : Double? = None,
) -> Style {
  { ..self, width, height, }
}

///|
pub fn Style::with_align(self : Style, align : @spec.Align) -> Style {
  { ..self, align, }
}

///|
pub fn Style::with_bold(self : Style, bold : Bool) -> Style {
  { ..self, bold, }
}
