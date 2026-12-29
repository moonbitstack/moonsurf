// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
test "a11y diff and apply roundtrip" {
  let vp = @spec.Viewport::new(320.0, 240.0)
  let b = @moonmath.Rect::from_xywh(10.0, 10.0, 100.0, 30.0)
  let f1 = @spec.Frame::new(vp, semantic=[
    @spec.SemanticNode::new("btn1", @spec.Button, b, label="Save"),
    @spec.SemanticNode::new("btn2", @spec.Button, b, label="Cancel"),
  ])
  let f2 = @spec.Frame::new(vp, semantic=[
    @spec.SemanticNode::new(
      "btn1",
      @spec.Button,
      b,
      label="Saved!",
      focused=true,
    ),
    @spec.SemanticNode::new("btn3", @spec.Text, b, label="Done"),
  ])
  let t1 = @spec.A11yTree::from_frame(f1)
  let t2 = @spec.A11yTree::from_frame(f2)
  let patch = @spec.A11yTree::diff(t1, t2)
  assert_false(patch.is_empty())
  assert_eq(patch.removed, ["btn2"])
  let patched = t1.apply(patch)
  assert_eq(patched.focus_id, Some("btn1"))
  assert_eq(patched.find("btn1").unwrap().name, "Saved!")
  assert_true(patched.find("btn2") is None)
  assert_eq(patched.find("btn3").unwrap().name, "Done")
}

///|
test "cellgrid wide char overwrite clears orphan half" {
  let g = @spec.CellGrid::new(6, 2)
  g.put_str(0, 0, "中A")
  assert_eq(g[(0, 0)].unwrap().width, 2)
  assert_eq(g[(1, 0)].unwrap().width, 0)
  assert_eq(g[(2, 0)].unwrap().glyph, "A")
  g.set(1, 0, { glyph: "x", style: @spec.CellStyle::default(), width: 1, })
  assert_eq(g[(0, 0)].unwrap().glyph, " ")
  assert_eq(g[(1, 0)].unwrap().glyph, "x")
}

///|
test "pass3d ndc ray points into scene" {
  let vp = @moonmath.Rect::from_xywh(0.0, 0.0, 800.0, 600.0)
  let p = @spec.Pass3D::new("main", vp)
  let (origin, dir) = p.ndc_ray(400.0, 300.0)
  assert_true(origin.x.abs() < 0.001)
  assert_true(origin.y.abs() < 0.001)
  assert_true(dir.length() > 0.99)
}

///|
test "physical key and host cmds construct cleanly" {
  let ev = @spec.Event::KeyPhysical(
    code=@spec.PhysicalKey::KeyS,
    key=@spec.Key::Char('s'),
    mods=@spec.Modifiers::new(ctrl=true),
    down=true,
    repeat=false,
  )
  match ev {
    @spec.KeyPhysical(code=@spec.PhysicalKey::KeyS, ..) => ()
    _ => fail("expected KeyPhysical")
  }
  let g = @spec.Event::Gesture(
    kind=@spec.GestureKind::Pinch(scale=1.5),
    x=10.0,
    y=20.0,
    mods=@spec.Modifiers::none(),
  )
  match g {
    @spec.Gesture(kind=@spec.GestureKind::Pinch(scale~), ..) =>
      assert_eq(scale, 1.5)
    _ => fail("expected Gesture")
  }
  let _ = @spec.HostCmd::SetFullscreen(true)
  let _ = @spec.HostCmd::ReadClipboard
}
