// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
test "laws smoke checks (all 8 theorems)" {
  assert_eq(@laws.grid_offset(3, 10, 20), 13)
  assert_eq(@laws.clamp_offset(-5, 10), 0)
  assert_eq(@laws.clamp_offset(15, 10), 10)
  assert_eq(@laws.selection_len(8, 2), 6)
  assert_eq(@laws.focus_next_idx(2, 3), 0)
  assert_eq(@laws.focus_prev_idx(0, 3), 2)
  assert_eq(@laws.focus_prev_next_inverse(1, 5), 1)
  assert_eq(@laws.spatial_candidate_in_bounds(9, 4), 3)
  assert_eq(@laws.bidi_level_bounded(200), 125)
  assert_eq(@laws.history_cursor_in_bounds(-2, 4), 0)
}
