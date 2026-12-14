// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// Whether a caret attaches to the preceding (`Upstream`) or following (`Downstream`) character.
#derive(Eq, Debug)
pub(all) enum TextAffinity {
  Upstream
  Downstream
}

///|
/// Logical character offset and directional affinity inside a text string.
#derive(Eq, Debug)
pub(all) struct Caret {
  offset : Int32
  affinity : TextAffinity
}

///|
/// Construct a `Caret` at logical `offset`.
pub fn Caret::new(
  offset : Int32,
  affinity~ : TextAffinity = Downstream,
) -> Caret {
  { offset, affinity, }
}

///|
/// Directional selection from `anchor` to `focus` in logical character offsets.
#derive(Eq, Debug)
pub(all) struct TextSelection {
  anchor : Caret
  focus : Caret
}

///|
/// Construct a collapsed `TextSelection` at `offset`.
pub fn TextSelection::collapsed(
  offset : Int32,
  affinity~ : TextAffinity = Downstream,
) -> TextSelection {
  let c = Caret::new(offset, affinity~)
  { anchor: c, focus: c, }
}

///|
/// Construct a `TextSelection` spanning `[anchor, focus]`.
pub fn TextSelection::range(anchor : Int32, focus : Int32) -> TextSelection {
  { anchor: Caret::new(anchor), focus: Caret::new(focus), }
}

///|
/// Whether `anchor` and `focus` point to the same logical offset.
pub fn TextSelection::is_collapsed(self : TextSelection) -> Bool {
  self.anchor.offset == self.focus.offset
}

///|
/// Smaller logical offset of the selection.
pub fn TextSelection::min_offset(self : TextSelection) -> Int32 {
  if self.anchor.offset <= self.focus.offset {
    self.anchor.offset
  } else {
    self.focus.offset
  }
}

///|
/// Larger logical offset of the selection.
pub fn TextSelection::max_offset(self : TextSelection) -> Int32 {
  if self.anchor.offset >= self.focus.offset {
    self.anchor.offset
  } else {
    self.focus.offset
  }
}

///|
/// Return `(min_offset, max_offset)`.
pub fn TextSelection::ordered_range(self : TextSelection) -> (Int32, Int32) {
  (self.min_offset(), self.max_offset())
}

///|
/// Clamp both endpoints into `[0, max_len]`.
pub fn TextSelection::clamp(
  self : TextSelection,
  max_len : Int32,
) -> TextSelection {
  let lo = if max_len < 0 { 0 } else { max_len }
  let clamp_i = fn(v : Int32) -> Int32 {
    if v < 0 {
      0
    } else if v > lo {
      lo
    } else {
      v
    }
  }
  {
    anchor: { ..self.anchor, offset: clamp_i(self.anchor.offset), },
    focus: { ..self.focus, offset: clamp_i(self.focus.offset), },
  }
}

///|
/// Bidirectional run in logical character index units `[start, stop)`.
#derive(Eq, Debug)
pub(all) struct BidiSpan {
  start : Int32
  stop : Int32
  level : Int32
  rtl : Bool
}

///|
/// Visual highlight rectangle for a contiguous selected run.
#derive(Eq, Debug)
pub(all) struct SelectionRect {
  x : Double
  y : Double
  width : Double
  height : Double
  rtl : Bool
}

///|
/// Resolve bidirectional runs using `moonfont/parley` UAX #9.
pub fn bidi_spans(
  text : StringView,
  rtl_base~ : Bool = false,
) -> Array[BidiSpan] {
  let base_dir = if rtl_base {
    @shape.Direction::Rtl
  } else {
    @shape.Direction::Ltr
  }
  let runs = @parley.resolve_bidi(text, base_dir~)
  runs.map(fn(r) {
    {
      start: r.start,
      stop: r.stop,
      level: r.level,
      rtl: r.direction == @shape.Direction::Rtl,
    }
  })
}

///|
/// Map visual display slots to logical character indices (`0..<len`).
pub fn logical_to_visual_order(
  text : StringView,
  rtl_base~ : Bool = false,
) -> Array[Int32] {
  let spans = bidi_spans(text, rtl_base~)
  let total = text.to_array().length()
  if total == 0 {
    return []
  }
  let order : Array[Int32] = []
  let runs = if rtl_base {
    let rev : Array[BidiSpan] = []
    let mut i = spans.length() - 1
    while i >= 0 {
      rev.push(spans[i])
      i = i - 1
    }
    rev
  } else {
    spans
  }
  for span in runs {
    let s = if span.start < 0 { 0 } else { span.start }
    let e = if span.stop > total { total } else { span.stop }
    if span.rtl {
      let mut idx = e - 1
      while idx >= s {
        order.push(idx)
        idx = idx - 1
      }
    } else {
      for idx = s; idx < e; idx = idx + 1 {
        order.push(idx)
      }
    }
  }
  order
}

///|
/// Move a logical caret offset visually by `delta` columns (`-1` left, `+1` right).
pub fn visual_move(
  text : StringView,
  offset : Int32,
  delta : Int32,
  rtl_base~ : Bool = false,
) -> Int32 {
  let order = logical_to_visual_order(text, rtl_base~)
  let n = order.length()
  if n == 0 || delta == 0 {
    return 0
  }
  let clamped = if offset < 0 {
    0
  } else if offset >= n {
    n - 1
  } else {
    offset
  }
  let mut vis = 0
  for i = 0; i < n; i = i + 1 {
    if order[i] == clamped {
      vis = i
      break
    }
  }
  let next_vis = if vis + delta < 0 {
    0
  } else if vis + delta >= n {
    n - 1
  } else {
    vis + delta
  }
  order[next_vis]
}

///|
/// Hit-test a visual `x` coordinate against a single line of text.
pub fn hit_test_line(
  text : StringView,
  x : Double,
  cell_width~ : Double = 8.0,
  rtl_base~ : Bool = false,
) -> Caret {
  let order = logical_to_visual_order(text, rtl_base~)
  let n = order.length()
  if n == 0 || cell_width <= 0.0 || x <= 0.0 {
    return Caret::new(0)
  }
  let slot_f = (x / cell_width).floor()
  let slot = slot_f.to_int()
  if slot >= n {
    return Caret::new(n, affinity=Upstream)
  }
  let frac = x - slot_f * cell_width
  let logical = order[slot]
  if frac >= cell_width * 0.5 {
    Caret::new(logical + 1, affinity=Upstream)
  } else {
    Caret::new(logical, affinity=Downstream)
  }
}

///|
/// Compute merged visual highlight rectangles for a logical `TextSelection`.
pub fn selection_rects(
  text : StringView,
  sel : TextSelection,
  origin_x~ : Double = 0.0,
  origin_y~ : Double = 0.0,
  cell_width~ : Double = 8.0,
  line_height~ : Double = 16.0,
  rtl_base~ : Bool = false,
) -> Array[SelectionRect] {
  let order = logical_to_visual_order(text, rtl_base~)
  let n = order.length()
  if n == 0 || sel.is_collapsed() || cell_width <= 0.0 || line_height <= 0.0 {
    return []
  }
  let spans = bidi_spans(text, rtl_base~)
  let is_rtl_char = fn(logical_idx : Int32) -> Bool {
    for sp in spans {
      if logical_idx >= sp.start && logical_idx < sp.stop {
        return sp.rtl
      }
    }
    rtl_base
  }
  let (lo, hi) = sel.ordered_range()
  let rects : Array[SelectionRect] = []
  let mut run_start : Int32 = -1
  let mut run_rtl = false
  for vis = 0; vis < n; vis = vis + 1 {
    let log = order[vis]
    let selected = log >= lo && log < hi
    let char_rtl = is_rtl_char(log)
    if selected {
      if run_start < 0 {
        run_start = vis
        run_rtl = char_rtl
      } else if char_rtl != run_rtl {
        let w = (vis - run_start).to_double() * cell_width
        rects.push({
          x: origin_x + run_start.to_double() * cell_width,
          y: origin_y,
          width: w,
          height: line_height,
          rtl: run_rtl,
        })
        run_start = vis
        run_rtl = char_rtl
      }
    } else if run_start >= 0 {
      let w = (vis - run_start).to_double() * cell_width
      rects.push({
        x: origin_x + run_start.to_double() * cell_width,
        y: origin_y,
        width: w,
        height: line_height,
        rtl: run_rtl,
      })
      run_start = -1
    }
  }
  if run_start >= 0 {
    let w = (n - run_start).to_double() * cell_width
    rects.push({
      x: origin_x + run_start.to_double() * cell_width,
      y: origin_y,
      width: w,
      height: line_height,
      rtl: run_rtl,
    })
  }
  rects
}

///|
/// Extract the selected substring in logical character order.
pub fn slice_selected_text(text : String, sel : TextSelection) -> String {
  let chars = text.to_array()
  let clamped = sel.clamp(chars.length())
  let (lo, hi) = clamped.ordered_range()
  if lo >= hi {
    return ""
  }
  let buf = StringBuilder()
  for i = lo; i < hi; i = i + 1 {
    buf.write_char(chars[i])
  }
  buf.to_string()
}
