// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// Compute a linear cell-buffer index within `[0, cols * rows)`.
pub fn cell_index(
  col : Int32,
  row : Int32,
  cols : Int32,
  rows : Int32,
) -> Int32 where {
  proof_require: cols > 0 &&
  rows > 0 &&
  cols <= 1024 &&
  rows <= 1024 &&
  col >= 0 &&
  col < cols &&
  row >= 0 &&
  row < rows,
  proof_ensure: r => r >= 0 && r < cols * rows,
} {
  row * cols + col
}

///|
/// Clamp a logical text caret offset into `[0, limit]`.
pub fn clamp_offset(
  offset : Int32,
  limit : Int32,
) -> Int32 where {
  proof_require: limit >= 0,
  proof_ensure: r => r >= 0 && r <= limit,
} {
  if offset < 0 {
    0
  } else if offset > limit {
    limit
  } else {
    offset
  }
}

///|
/// Compute the non-negative character span length between `anchor` and `focus`.
pub fn selection_len(
  anchor : Int32,
  focus : Int32,
) -> Int32 where {
  proof_require: anchor >= 0 &&
  focus >= 0 &&
  anchor <= 1073741823 &&
  focus <= 1073741823,
  proof_ensure: r => r >= 0,
} {
  if anchor <= focus {
    focus - anchor
  } else {
    anchor - focus
  }
}

///|
/// Advance a focus-ring index forward by one slot with wrap-around.
pub fn focus_next_idx(
  cur : Int32,
  total : Int32,
) -> Int32 where {
  proof_require: total > 0 && cur >= 0 && cur < total,
  proof_ensure: r => r >= 0 && r < total,
} {
  let nxt = cur + 1
  if nxt >= total {
    0
  } else {
    nxt
  }
}
