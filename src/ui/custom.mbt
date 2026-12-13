// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// Open third-party custom widget contract supporting dual-mode rendering across
/// pixel/GPU backends (`draw_pixel`), terminal cell-grid backends (`draw_cells`),
/// and semantic DOM/accessibility backends (`semantic`).
pub(open) trait Widget {
  fn widget_name(Self) -> String
  fn measure(Self, line_height : Double) -> (Double, Double)
  fn draw_pixel(
    Self,
    bounds : @moonmath.Rect,
    palette : Palette,
    focused : Bool,
    hovered : Bool,
  ) -> Array[@spec.DrawCmd]
  fn draw_cells(
    Self,
    grid : @spec.CellGrid,
    x : Int32,
    y : Int32,
    w : Int32,
    h : Int32,
    palette : Palette,
    focused : Bool,
    hovered : Bool,
  ) -> Unit
  fn semantic(
    Self,
    id : NodeId,
    bounds : @moonmath.Rect,
    focused : Bool,
    disabled : Bool,
  ) -> @spec.SemanticNode
}
