// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
#coverage.skip
fn main {
  let vp = @spec.Viewport::new(800.0, 600.0, cols=80, rows=24, focused=true)
  let r_btn = @moonmath.Rect::new(
    @moonmath.Vec2::new(12.0, 24.0),
    @moonmath.Vec2::new(120.0, 36.0),
  )
  let btn = @spec.SemanticNode::new(
    "submit",
    @spec.Button,
    r_btn,
    label="Submit",
    focused=true,
  )
  let frame = @spec.Frame::new(vp, title="Demo", semantic=[btn], host_cmds=[
    @spec.Announce("Ready"),
  ])
  let tree = @spec.A11yTree::from_frame(frame)
  println("A11Y:" + tree.to_json_string())

  let text = "Hi שלום!"
  let order = @spec.logical_to_visual_order(text)
  let sel = @spec.TextSelection::range(1, 5)
  let rects = @spec.selection_rects(
    text,
    sel,
    cell_width=10.0,
    line_height=20.0,
  )
  let order_s = order.map(fn(x) { x.to_string() }).join(",")
  println("ORDER:[" + order_s + "]")
  println("RECTS:" + rects.length().to_string())
  println("SLICE:" + @spec.slice_selected_text(text, sel))
}
