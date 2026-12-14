// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
test "A11yTree::from_frame flattens semantic hierarchy, focus, actions, and announcements" {
  let vp = @spec.Viewport::new(800.0, 600.0, focused=true)
  let r_btn = @moonmath.Rect::new(
    @moonmath.Vec2::new(10.0, 20.0),
    @moonmath.Vec2::new(120.0, 36.0),
  )
  let r_chk = @moonmath.Rect::new(
    @moonmath.Vec2::new(10.0, 64.0),
    @moonmath.Vec2::new(24.0, 24.0),
  )
  let r_dis = @moonmath.Rect::new(
    @moonmath.Vec2::new(10.0, 96.0),
    @moonmath.Vec2::new(120.0, 36.0),
  )
  let r_pnl = @moonmath.Rect::new(
    @moonmath.Vec2::new(0.0, 0.0),
    @moonmath.Vec2::new(300.0, 200.0),
  )
  let btn = @spec.SemanticNode::new(
    "ok",
    @spec.Button,
    r_btn,
    label="Submit",
    focused=true,
  )
  let chk = @spec.SemanticNode::new(
    "agree",
    @spec.Checkbox,
    r_chk,
    label="Agree",
    checked=true,
  )
  let dis = @spec.SemanticNode::new(
    "del",
    @spec.Button,
    r_dis,
    label="Delete",
    disabled=true,
  )
  let panel = @spec.SemanticNode::new(
    "form",
    @spec.Panel,
    r_pnl,
    label="Form",
    children=[btn, chk, dis],
  )
  let frame = @spec.Frame::new(vp, title="Checkout", semantic=[panel], host_cmds=[
    @spec.Announce("Saved \"draft\""),
  ])
  let tree = @spec.A11yTree::from_frame(frame)
  assert_eq(tree.root_id, "__root__")
  assert_eq(tree.focus_id, Some("ok"))
  assert_eq(tree.announcements, ["Saved \"draft\""])
  assert_eq(tree.nodes.length(), 5)

  let ok_node = tree.find("ok").unwrap()
  assert_eq(ok_node.parent, Some("form"))
  assert_eq(ok_node.role, "button")
  assert_eq(ok_node.actions, [@spec.Focus, @spec.Click])
  assert_eq(ok_node.state.checked, None)

  let chk_node = tree.find("agree").unwrap()
  assert_eq(chk_node.role, "checkbox")
  assert_eq(chk_node.state.checked, Some(true))
  assert_eq(chk_node.actions, [@spec.Focus, @spec.Toggle])

  let dis_node = tree.find("del").unwrap()
  assert_eq(dis_node.actions, [])

  let json = tree.to_json_string()
  assert_true(json.contains("\"root_id\":\"__root__\""))
  assert_true(json.contains("\"focus_id\":\"ok\""))
  assert_true(json.contains("\"announcements\":[\"Saved \\\"draft\\\"\"]"))
  assert_true(json.contains("\"role\":\"checkbox\""))
}
