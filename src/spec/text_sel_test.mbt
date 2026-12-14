// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
test "bidi_spans and logical_to_visual_order handle LTR, RTL, and mixed text" {
  let ltr = @spec.logical_to_visual_order("abc")
  assert_eq(ltr, [0, 1, 2])

  let rtl = @spec.logical_to_visual_order("שלום")
  assert_eq(rtl, [3, 2, 1, 0])

  // "Hi שלום!" -> logical: 0:'H', 1:'i', 2:' ', 3..7:RTL, 7:'!'
  let mixed = @spec.logical_to_visual_order("Hi שלום!")
  assert_eq(mixed.length(), 8)
  assert_eq(mixed[0], 0)
  assert_eq(mixed[1], 1)
  assert_eq(mixed[2], 2)
  // RTL run reversed in visual order
  assert_eq(mixed[3], 6)
  assert_eq(mixed[4], 5)
  assert_eq(mixed[5], 4)
  assert_eq(mixed[6], 3)
  assert_eq(mixed[7], 7)
}

///|
test "visual_move, hit_test_line, selection_rects, and slice_selected_text" {
  let text = "Hi שלום!"
  assert_eq(@spec.visual_move(text, 2, 1), 6)
  assert_eq(@spec.visual_move(text, 6, -1), 2)

  let caret = @spec.hit_test_line(text, 25.0, cell_width=8.0)
  assert_eq(caret.offset, 6)

  // Selecting logical [1, 5) spans 'i', ' ', and two RTL chars -> split into LTR + RTL visual rects
  let sel = @spec.TextSelection::range(1, 5)
  let rects = @spec.selection_rects(
    text,
    sel,
    cell_width=10.0,
    line_height=20.0,
  )
  assert_eq(rects.length(), 2)
  assert_eq(rects[0].x, 10.0)
  assert_eq(rects[0].width, 20.0)
  assert_eq(rects[0].rtl, false)
  assert_eq(rects[1].x, 50.0)
  assert_eq(rects[1].width, 20.0)
  assert_eq(rects[1].rtl, true)

  assert_eq(@spec.slice_selected_text(text, sel), "i של")
}
