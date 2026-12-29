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

///|
/// Offscreen render-target texture slot descriptor for embedding 3D passes.
#derive(Eq, Debug)
pub(all) struct TextureSlot {
  id : String
  width : Int32
  height : Int32
  sample_count : Int32
  has_depth : Bool
  srgb : Bool
}

///|
/// Construct a TextureSlot descriptor.
pub fn TextureSlot::new(
  id : String,
  width : Int32,
  height : Int32,
  sample_count~ : Int32 = 1,
  has_depth~ : Bool = true,
  srgb~ : Bool = true,
) -> TextureSlot {
  { id, width, height, sample_count, has_depth, srgb, }
}

///|
/// Open external 3D renderer hook invoked by GPU/software compositors.
pub(open) trait Pass3DHook {
  fn render_pass(Self, Pass3D, TextureSlot) -> Unit raise Refused
}

///|
/// Compute a normalized device-coordinate ray `(origin, direction)` inside this
/// `Pass3D` viewport for a logical screen coordinate `(px, py)`.
pub fn Pass3D::ndc_ray(
  self : Pass3D,
  px : Double,
  py : Double,
) -> (@moonmath.Vec3, @moonmath.Vec3) {
  let vx = self.viewport.origin.x.to_double()
  let vy = self.viewport.origin.y.to_double()
  let vw = self.viewport.size.x.to_double()
  let vh = self.viewport.size.y.to_double()
  let ndc_x = if vw > 0.0 { (px - vx) / vw * 2.0 - 1.0 } else { 0.0 }
  let ndc_y = if vh > 0.0 { 1.0 - (py - vy) / vh * 2.0 } else { 0.0 }
  let vp = self.proj * self.view
  match vp.inverse() {
    Some(inv) => {
      let near = inv.mul_vec4(
        @moonmath.Vec4::new(
          Float::from_double(ndc_x),
          Float::from_double(ndc_y),
          -1.0,
          1.0,
        ),
      )
      let far = inv.mul_vec4(
        @moonmath.Vec4::new(
          Float::from_double(ndc_x),
          Float::from_double(ndc_y),
          1.0,
          1.0,
        ),
      )
      let nw : Float = if near.w.abs() > 0.000001 { near.w } else { 1.0 }
      let fw : Float = if far.w.abs() > 0.000001 { far.w } else { 1.0 }
      let origin = @moonmath.Vec3::new(near.x / nw, near.y / nw, near.z / nw)
      let end = @moonmath.Vec3::new(far.x / fw, far.y / fw, far.z / fw)
      let dir = (end - origin).normalize()
      (origin, dir)
    }
    None =>
      (
        @moonmath.Vec3::new(
          Float::from_double(ndc_x),
          Float::from_double(ndc_y),
          0.0,
        ),
        @moonmath.Vec3::new(0.0, 0.0, -1.0),
      )
  }
}
