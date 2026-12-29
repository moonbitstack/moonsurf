///|
/// Lower a SemanticNode tree into flat Draw2D commands.
pub fn semantic_to_draw(
  nodes : Array[@spec.SemanticNode],
) -> Array[@spec.DrawCmd] {
  let out : Array[@spec.DrawCmd] = []
  for node in nodes {
    emit_node(node, out)
  }
  out
}

///|
fn emit_node(node : @spec.SemanticNode, out : Array[@spec.DrawCmd]) -> Unit {
  let fill : @spec.Fill? = match node.style.bg {
    Some(c) => Some(@spec.Fill::Solid(c))
    None =>
      match node.role {
        Button => Some(@spec.Fill::Solid(@moonrgba.Color::rgb(48, 86, 168)))
        TextInput => Some(@spec.Fill::Solid(@moonrgba.Color::rgb(24, 28, 36)))
        _ => None
      }
  }
  let stroke : @spec.Stroke? = match node.style.border {
    Some(c) =>
      Some(
        @spec.Stroke::new(
          c,
          width=if node.style.border_width > 0.0 {
            node.style.border_width
          } else {
            1.0
          },
        ),
      )
    None =>
      if node.focused {
        Some(@spec.Stroke::new(@moonrgba.Color::rgb(96, 165, 250), width=2.0))
      } else {
        None
      }
  }
  match (fill, stroke) {
    (None, None) => ()
    _ =>
      out.push(
        @spec.DrawCmd::Rect(
          rect=node.bounds,
          radius=node.style.radius,
          fill~,
          stroke~,
        ),
      )
  }
  let text = if node.value.length() > 0 && node.label.length() > 0 {
    node.label + ": " + node.value
  } else if node.value.length() > 0 {
    node.value
  } else {
    node.label
  }
  if text.length() > 0 {
    let fg = match node.style.fg {
      Some(c) => c
      None => @moonrgba.Color::rgb(236, 240, 248)
    }
    let x = node.bounds.origin.x.to_double() + node.style.padding
    let y = node.bounds.origin.y.to_double() +
      node.style.padding +
      node.style.font_size
    out.push(
      @spec.DrawCmd::TextRun(
        x~,
        y~,
        text~,
        size=node.style.font_size,
        font="sans-serif",
        color=fg,
        align=@spec.Align::Start,
      ),
    )
  }
  for child in node.children {
    emit_node(child, out)
  }
}

///|
/// Lower a CellGrid into Draw2D background rects and monospace TextRuns.
pub fn cells_to_draw(
  grid : @spec.CellGrid,
  origin~ : @moonmath.Vec2 = @moonmath.Vec2::zero(),
  cell_w~ : Double = 9.0,
  cell_h~ : Double = 18.0,
) -> Array[@spec.DrawCmd] {
  let out : Array[@spec.DrawCmd] = []
  let ox = origin.x.to_double()
  let oy = origin.y.to_double()
  for r in 0..<grid.rows {
    for c in 0..<grid.cols {
      match grid.get(c, r) {
        None => ()
        Some(cell) => {
          let x = ox + c.to_double() * cell_w
          let y = oy + r.to_double() * cell_h
          let (fg, bg) = resolve_cell_colors(cell.style)
          match bg {
            Some(bg_col) =>
              out.push(
                @spec.DrawCmd::Rect(
                  rect=@moonmath.Rect::from_xywh(
                    Float::from_double(x),
                    Float::from_double(y),
                    Float::from_double(cell_w),
                    Float::from_double(cell_h),
                  ),
                  radius=0.0,
                  fill=Some(@spec.Fill::Solid(bg_col)),
                  stroke=None,
                ),
              )
            None => ()
          }
          if cell.glyph != " " && cell.glyph.length() > 0 {
            out.push(
              @spec.DrawCmd::TextRun(
                x~,
                y=y + cell_h * 0.78,
                text=cell.glyph,
                size=cell_h * 0.78,
                font="monospace",
                color=fg,
                align=@spec.Align::Start,
              ),
            )
          }
        }
      }
    }
  }
  out
}

///|
fn resolve_cell_colors(
  s : @spec.CellStyle,
) -> (@moonrgba.Color, @moonrgba.Color?) {
  let base_fg = match s.fg {
    Some(c) => c
    None => @moonrgba.Color::rgb(230, 234, 240)
  }
  if s.inverse {
    let inv_fg = match s.bg {
      Some(c) => c
      None => @moonrgba.Color::rgb(18, 20, 24)
    }
    (inv_fg, Some(base_fg))
  } else {
    (base_fg, s.bg)
  }
}

///|
/// Flatten all Semantic, Draw2D, and Cells tiers of a Frame into pure Draw2D commands.
pub fn flatten(
  frame : @spec.Frame,
  cell_w~ : Double = 9.0,
  cell_h~ : Double = 18.0,
) -> Array[@spec.DrawCmd] {
  let out : Array[@spec.DrawCmd] = []
  for cmd in semantic_to_draw(frame.semantic) {
    out.push(cmd)
  }
  for cmd in frame.draw {
    match cmd {
      Cells(grid~, origin~, cell_w=cw, cell_h=ch) =>
        for sub in cells_to_draw(grid, origin~, cell_w=cw, cell_h=ch) {
          out.push(sub)
        }
      Retained(cmds=inner, ..) =>
        for sub in inner {
          out.push(sub)
        }
      _ => out.push(cmd)
    }
  }
  match frame.cells {
    Some(grid) =>
      for sub in cells_to_draw(grid, cell_w~, cell_h~) {
        out.push(sub)
      }
    None => ()
  }
  out
}

///|
/// Rasterize a Frame's Semantic and Draw2D layers into a CellGrid of `cols` by `rows`.
pub fn draw_to_cells(
  frame : @spec.Frame,
  cols~ : Int32 = 0,
  rows~ : Int32 = 0,
) -> @spec.CellGrid {
  let w = if cols > 0 {
    cols
  } else if frame.viewport.cols > 0 {
    frame.viewport.cols
  } else {
    80
  }
  let h = if rows > 0 {
    rows
  } else if frame.viewport.rows > 0 {
    frame.viewport.rows
  } else {
    24
  }
  match frame.cells {
    Some(g) if g.cols == w &&
      g.rows == h &&
      frame.draw.length() == 0 &&
      frame.semantic.length() == 0 => return g
    _ => ()
  }
  let base_style = match frame.cells {
    Some(_) => @spec.CellStyle::default()
    None => @spec.CellStyle::new(bg=frame.background)
  }
  let grid = @spec.CellGrid::new(w, h, style=base_style)
  let sx = if frame.viewport.width > 0.0 {
    w.to_double() / frame.viewport.width
  } else {
    1.0 / 9.0
  }
  let sy = if frame.viewport.height > 0.0 {
    h.to_double() / frame.viewport.height
  } else {
    1.0 / 18.0
  }
  let cmds : Array[@spec.DrawCmd] = []
  for cmd in semantic_to_draw(frame.semantic) {
    cmds.push(cmd)
  }
  for cmd in frame.draw {
    cmds.push(cmd)
  }
  for cmd in cmds {
    match cmd {
      Rect(rect~, fill~, stroke~, ..) => {
        let c0 = (rect.origin.x.to_double() * sx).to_int()
        let r0 = (rect.origin.y.to_double() * sy).to_int()
        let cw = (rect.size.x.to_double() * sx).to_int()
        let ch = (rect.size.y.to_double() * sy).to_int()
        let cw2 = if cw < 1 { 1 } else { cw }
        let ch2 = if ch < 1 { 1 } else { ch }
        let bg = match fill {
          Some(@spec.Fill::Solid(c)) => Some(c)
          Some(@spec.Fill::LinearGradient(stops~, ..))
          | Some(@spec.Fill::RadialGradient(stops~, ..)) =>
            if stops.length() > 0 {
              Some(stops[0].color)
            } else {
              None
            }
          None => None
        }
        if bg is Some(_) {
          grid.fill_rect(c0, r0, cw2, ch2, style=@spec.CellStyle::new(bg?))
        }
        match stroke {
          Some(st) => {
            let bstyle = @spec.CellStyle::new(fg=st.color)
            for c in c0..<(c0 + cw2) {
              grid.set(c, r0, { glyph: "-", style: bstyle, width: 1, })
              grid.set(c, r0 + ch2 - 1, { glyph: "-", style: bstyle, width: 1, })
            }
            for r in r0..<(r0 + ch2) {
              grid.set(c0, r, { glyph: "|", style: bstyle, width: 1, })
              grid.set(c0 + cw2 - 1, r, { glyph: "|", style: bstyle, width: 1, })
            }
          }
          None => ()
        }
      }
      Circle(cx~, cy~, r~, fill~, ..) => {
        let c0 = ((cx - r) * sx).to_int()
        let r0 = ((cy - r) * sy).to_int()
        let cw = (r * 2.0 * sx).to_int()
        let ch = (r * 2.0 * sy).to_int()
        let bg = match fill {
          Some(@spec.Fill::Solid(c)) => Some(c)
          _ => None
        }
        grid.fill_rect(
          c0,
          r0,
          if cw < 1 {
            1
          } else {
            cw
          },
          if ch < 1 {
            1
          } else {
            ch
          },
          glyph="*",
          style=@spec.CellStyle::new(fg?=bg),
        )
      }
      TextRun(x~, y~, text~, color~, ..) => {
        let c = (x * sx).to_int()
        let r = ((y - 6.0) * sy).to_int()
        let rr = if r < 0 { 0 } else if r >= h { h - 1 } else { r }
        grid.put_str(c, rr, text, style=@spec.CellStyle::new(fg=color))
      }
      _ => ()
    }
  }
  match frame.cells {
    Some(src) =>
      for r in 0..<src.rows {
        for c in 0..<src.cols {
          match src.get(c, r) {
            Some(cell) if cell.glyph != " " ||
              cell.style != @spec.CellStyle::default() => grid.set(c, r, cell)
            _ => ()
          }
        }
      }
    None => ()
  }
  grid
}
