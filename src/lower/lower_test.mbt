///|
test "semantic_to_draw and draw_to_cells" {
  let vp = @spec.Viewport::new(800.0, 240.0, cols=40, rows=12)
  let btn = @spec.SemanticNode::new(
    "ok",
    @spec.Role::Button,
    @moonmath.Rect::from_xywh(40.0, 20.0, 200.0, 40.0),
    label="Submit",
    focused=true,
  )
  let frame = @spec.Frame::new(vp, semantic=[btn])
  let cmds = @lower.flatten(frame)
  assert_eq(cmds.length(), 2)
  let grid = @lower.draw_to_cells(frame, cols=40, rows=12)
  assert_eq(grid.cols, 40)
  assert_eq(grid.rows, 12)
}
