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

///|
test "svg render emits wai-aria semantic groups and radial gradient" {
  let vp = @spec.Viewport::new(320.0, 200.0)
  let frame = @spec.Frame::new(
    vp,
    title="Demo",
    semantic=[
      @spec.SemanticNode::new(
        "ok",
        @spec.Button,
        @moonmath.Rect::from_xywh(10.0, 10.0, 80.0, 30.0),
        label="Confirm",
        focused=true,
      ),
    ],
    draw=[
      @spec.DrawCmd::Circle(
        cx=50.0,
        cy=50.0,
        r=20.0,
        fill=Some(
          @spec.Fill::RadialGradient(cx=50.0, cy=50.0, r=20.0, stops=[
            { offset: 0.0, color: @moonrgba.Color::rgb(255, 255, 255), },
            { offset: 1.0, color: @moonrgba.Color::rgb(0, 0, 0), },
          ]),
        ),
        stroke=None,
      ),
    ],
  )
  let s = @svg.render(frame)
  assert_true(s.contains("role=\"button\""))
  assert_true(s.contains("aria-label=\"Confirm\""))
  assert_true(s.contains("<radialGradient"))
}
