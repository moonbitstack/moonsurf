///|
/// Semantic widget role for DOM, accessibility, and lowering.
#derive(Eq, Debug)
pub(all) enum Role {
  Container
  Row
  Column
  Grid
  Panel
  Scroll
  Tabs
  Modal
  Split
  Heading(Int32)
  Text
  Button
  TextInput
  TextArea
  Checkbox
  Radio
  Switch
  Slider
  Select
  List
  ListItem
  Table
  Progress
  Spinner
  Badge
  Separator
  Link
  Image
  ColorPicker
  CanvasSlot
  Custom(String)
}

///|
/// Visual hints attached to a SemanticNode.
#derive(Debug)
pub(all) struct SemStyle {
  bg : @moonrgba.Color?
  fg : @moonrgba.Color?
  border : @moonrgba.Color?
  border_width : Double
  radius : Double
  padding : Double
  font_size : Double
}

///|
/// Equality for SemStyle.
pub impl Eq for SemStyle with fn equal(self, other) {
  color_opt_eq(self.bg, other.bg) &&
  color_opt_eq(self.fg, other.fg) &&
  color_opt_eq(self.border, other.border) &&
  self.border_width == other.border_width &&
  self.radius == other.radius &&
  self.padding == other.padding &&
  self.font_size == other.font_size
}

///|
/// Default semantic node style.
pub fn SemStyle::default() -> SemStyle {
  {
    bg: None,
    fg: None,
    border: None,
    border_width: 0.0,
    radius: 0.0,
    padding: 4.0,
    font_size: 14.0,
  }
}

///|
/// Construct a SemStyle with optional overrides.
pub fn SemStyle::new(
  bg~ : @moonrgba.Color? = None,
  fg~ : @moonrgba.Color? = None,
  border~ : @moonrgba.Color? = None,
  border_width~ : Double = 0.0,
  radius~ : Double = 0.0,
  padding~ : Double = 4.0,
  font_size~ : Double = 14.0,
) -> SemStyle {
  { bg, fg, border, border_width, radius, padding, font_size, }
}

///|
/// Retained-like semantic tree node emitted by widgets for DOM or lowered drawing.
#derive(Eq, Debug)
pub(all) struct SemanticNode {
  id : String
  role : Role
  bounds : @moonmath.Rect
  label : String
  value : String
  checked : Bool
  disabled : Bool
  focused : Bool
  style : SemStyle
  children : Array[SemanticNode]
}

///|
/// Construct a SemanticNode.
pub fn SemanticNode::new(
  id : String,
  role : Role,
  bounds : @moonmath.Rect,
  label~ : String = "",
  value~ : String = "",
  checked~ : Bool = false,
  disabled~ : Bool = false,
  focused~ : Bool = false,
  style~ : SemStyle = SemStyle::default(),
  children~ : Array[SemanticNode] = [],
) -> SemanticNode {
  {
    id,
    role,
    bounds,
    label,
    value,
    checked,
    disabled,
    focused,
    style,
    children,
  }
}
