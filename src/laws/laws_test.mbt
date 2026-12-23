// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
test "surf law invariants" {
  assert_eq(@laws.grid_offset(3, 10, 20), 13)
  assert_eq(@laws.clamp_offset(-1, 8), 0)
  assert_eq(@laws.clamp_offset(12, 8), 8)
  assert_eq(@laws.selection_len(2, 7), 5)
  assert_eq(@laws.selection_len(7, 2), 5)
  assert_eq(@laws.focus_next_idx(3, 4), 0)
  assert_eq(@laws.focus_next_idx(1, 4), 2)
}
