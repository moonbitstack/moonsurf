// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// Compute a linear cell-buffer offset inside `[0, total]` given a row base offset.
pub fn grid_offset(
  col : Int32,
  row_base : Int32,
  total : Int32,
) -> Int32 where {
  proof_require: total >= 0 &&
  row_base >= 0 &&
  col >= 0 &&
  row_base <= total &&
  col <= total - row_base,
  proof_ensure: r => r >= 0 && r <= total,
} {
  row_base + col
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

///|
/// Move a focus-ring index backward by one slot with wrap-around.
pub fn focus_prev_idx(
  cur : Int32,
  total : Int32,
) -> Int32 where {
  proof_require: total > 0 && cur >= 0 && cur < total,
  proof_ensure: r => r >= 0 && r < total,
} {
  if cur == 0 {
    total - 1
  } else {
    cur - 1
  }
}

///|
/// Stepping forward then backward on a non-empty focus ring restores `cur`.
pub fn focus_prev_next_inverse(
  cur : Int32,
  total : Int32,
) -> Int32 where {
  proof_require: total > 0 && cur >= 0 && cur < total,
  proof_ensure: r => r == cur,
} {
  let nxt = if cur + 1 >= total { 0 } else { cur + 1 }
  if nxt == 0 {
    total - 1
  } else {
    nxt - 1
  }
}

///|
/// A selected spatial focus candidate index always remains inside `[0, count)`.
pub fn spatial_candidate_in_bounds(
  candidate : Int32,
  count : Int32,
) -> Int32 where {
  proof_require: count > 0,
  proof_ensure: r => r >= 0 && r < count,
} {
  if candidate < 0 {
    0
  } else if candidate >= count {
    count - 1
  } else {
    candidate
  }
}

///|
/// UAX #9 bidirectional embedding level stays bounded within `[0, 125]`.
pub fn bidi_level_bounded(
  raw : Int32,
) -> Int32 where {
  proof_ensure: r => r >= 0 && r <= 125,
} {
  if raw < 0 {
    0
  } else if raw > 125 {
    125
  } else {
    raw
  }
}

///|
/// CRDT/Store undo-redo history cursor always stays within `[0, len - 1]`.
pub fn history_cursor_in_bounds(
  cursor : Int32,
  len : Int32,
) -> Int32 where {
  proof_require: len > 0,
  proof_ensure: r => r >= 0 && r < len,
} {
  if cursor < 0 {
    0
  } else if cursor >= len {
    len - 1
  } else {
    cursor
  }
}
