///|
test "svg render escapes text and produces valid svg" {
  let vp = @spec.Viewport::new(400.0, 200.0)
  let backend = @svg.SvgBackend::new(vp)
  let frame = @spec.Frame::new(vp, draw=[
    @spec.DrawCmd::TextRun(
      x=16.0,
      y=32.0,
      text="<a & b>",
      size=14.0,
      font="sans-serif",
      color=@moonrgba.Color::rgb(255, 255, 255),
      align=@spec.Align::Start,
    ),
  ])
  try! @spec.Backend::present(backend, frame)
  let s = backend.output()
  assert_true(s.has_prefix("<svg "))
  assert_true(s.contains("&lt;a &amp; b&gt;"))
  assert_true(s.has_suffix("</svg>"))
}
