///|
/// 3D viewport pass slot embedded inside a moonsurf Frame.
#derive(Debug)
pub(all) struct Pass3D {
  id : String
  viewport : @moonmath.Rect
  clear_color : @moonrgba.Color
  view : @moonmath.Mat4
  proj : @moonmath.Mat4
  scene_tag : String
}

///|
/// Construct a Pass3D slot.
pub fn Pass3D::new(
  id : String,
  viewport : @moonmath.Rect,
  clear_color~ : @moonrgba.Color = @moonrgba.Color::black(),
  view~ : @moonmath.Mat4 = @moonmath.Mat4::identity(),
  proj~ : @moonmath.Mat4 = @moonmath.Mat4::identity(),
  scene_tag~ : String = "default",
) -> Pass3D {
  { id, viewport, clear_color, view, proj, scene_tag, }
}
