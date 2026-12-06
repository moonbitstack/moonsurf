///|
test "record backend deterministic snapshot and diff" {
  let vp = @spec.Viewport::new(320.0, 200.0)
  let rec = @record.RecordBackend::new(vp)
  let f1 = @spec.Frame::new(vp, draw=[
    @spec.DrawCmd::Circle(
      cx=50.5,
      cy=60.0,
      r=12.0,
      fill=Some(@spec.Fill::Solid(@moonrgba.Color::rgb(255, 0, 0))),
      stroke=None,
    ),
  ])
  try! @spec.Backend::present(rec, f1)
  let s1 = rec.last().unwrap()
  assert_true(s1.contains("draw circle 50+32/64,60 r=12"))
  assert_eq(@record.diff(s1, s1).length(), 0)
}
