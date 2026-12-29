///|
/// Stroke parameters for 2D vector commands.
#derive(Debug)
pub(all) struct Stroke {
  color : @moonrgba.Color
  width : Double
  cap : String
  join : String
}

///|
/// Equality for Stroke.
pub impl Eq for Stroke with fn equal(self, other) {
  color_eq(self.color, other.color) &&
  self.width == other.width &&
  self.cap == other.cap &&
  self.join == other.join
}

///|
/// Construct a Stroke.
pub fn Stroke::new(
  color : @moonrgba.Color,
  width~ : Double = 1.0,
  cap~ : String = "butt",
  join~ : String = "miter",
) -> Stroke {
  { color, width, cap, join, }
}

///|
/// Box shadow parameters for 2D surfaces.
#derive(Debug)
pub(all) struct BoxShadow {
  dx : Double
  dy : Double
  blur : Double
  spread : Double
  color : @moonrgba.Color
}

///|
/// Equality for BoxShadow.
pub impl Eq for BoxShadow with fn equal(self, other) {
  self.dx == other.dx &&
  self.dy == other.dy &&
  self.blur == other.blur &&
  self.spread == other.spread &&
  color_eq(self.color, other.color)
}

///|
/// Construct a BoxShadow.
pub fn BoxShadow::new(
  color : @moonrgba.Color,
  dx~ : Double = 0.0,
  dy~ : Double = 2.0,
  blur~ : Double = 8.0,
  spread~ : Double = 0.0,
) -> BoxShadow {
  { dx, dy, blur, spread, color, }
}

///|
/// Gradient stop.
#derive(Debug)
pub(all) struct ColorStop {
  offset : Double
  color : @moonrgba.Color
}

///|
/// Equality for ColorStop.
pub impl Eq for ColorStop with fn equal(self, other) {
  self.offset == other.offset && color_eq(self.color, other.color)
}

///|
/// Fill paint for 2D primitives.
#derive(Debug)
pub(all) enum Fill {
  Solid(@moonrgba.Color)
  LinearGradient(
    x0~ : Double,
    y0~ : Double,
    x1~ : Double,
    y1~ : Double,
    stops~ : Array[ColorStop],
  )
  RadialGradient(
    cx~ : Double,
    cy~ : Double,
    r~ : Double,
    stops~ : Array[ColorStop],
  )
}

///|
/// Equality for Fill.
pub impl Eq for Fill with fn equal(self, other) {
  match (self, other) {
    (Solid(a), Solid(b)) => color_eq(a, b)
    (
      LinearGradient(x0=ax0, y0=ay0, x1=ax1, y1=ay1, stops=as_),
      LinearGradient(x0=bx0, y0=by0, x1=bx1, y1=by1, stops=bs_),
    ) => ax0 == bx0 && ay0 == by0 && ax1 == bx1 && ay1 == by1 && as_ == bs_
    (
      RadialGradient(cx=acx, cy=acy, r=ar, stops=as_),
      RadialGradient(cx=bcx, cy=bcy, r=br, stops=bs_),
    ) => acx == bcx && acy == bcy && ar == br && as_ == bs_
    _ => false
  }
}

///|
/// Path segment operations.
#derive(Eq, Debug)
pub(all) enum PathOp {
  MoveTo(Double, Double)
  LineTo(Double, Double)
  QuadTo(Double, Double, Double, Double)
  CubicTo(Double, Double, Double, Double, Double, Double)
  Close
}

///|
/// Vertex for 2D triangle meshes.
#derive(Debug)
pub(all) struct Vertex2D {
  pos : @moonmath.Vec2
  uv : @moonmath.Vec2
  color : @moonrgba.Color
}

///|
/// Equality for Vertex2D.
pub impl Eq for Vertex2D with fn equal(self, other) {
  self.pos == other.pos &&
  self.uv == other.uv &&
  color_eq(self.color, other.color)
}

///|
/// Horizontal text alignment.
#derive(Eq, Debug)
pub(all) enum Align {
  Start
  Center
  End
}

///|
/// Draw2D display list command.
#derive(Debug)
pub(all) enum DrawCmd {
  Rect(
    rect~ : @moonmath.Rect,
    radius~ : Double,
    fill~ : Fill?,
    stroke~ : Stroke?,
  )
  Shadow(rect~ : @moonmath.Rect, radius~ : Double, shadow~ : BoxShadow)
  Circle(
    cx~ : Double,
    cy~ : Double,
    r~ : Double,
    fill~ : Fill?,
    stroke~ : Stroke?,
  )
  Path(ops~ : Array[PathOp], fill~ : Fill?, stroke~ : Stroke?)
  TextRun(
    x~ : Double,
    y~ : Double,
    text~ : String,
    size~ : Double,
    font~ : String,
    color~ : @moonrgba.Color,
    align~ : Align,
  )
  Image(id~ : String, dst~ : @moonmath.Rect, opacity~ : Double)
  Mesh2D(vertices~ : Array[Vertex2D], indices~ : Array[Int32])
  Cells(
    grid~ : CellGrid,
    origin~ : @moonmath.Vec2,
    cell_w~ : Double,
    cell_h~ : Double,
  )
  Retained(id~ : String, digest~ : UInt64, cmds~ : Array[DrawCmd])
  PushClip(@moonmath.Rect)
  PopClip
  PushTransform(@moonmath.Affine2)
  PopTransform
  PushOpacity(Double)
  PopOpacity
}
