///|
struct CounterApp {
  mut count : Int32
}

///|
impl @spec.App for CounterApp with fn step(self, raw) {
  for ev in raw.events {
    match ev {
      @spec.Event::KeyDown(key=@spec.Key::Char('+'), ..) => self.count += 1
      _ => ()
    }
  }
  let grid = @spec.CellGrid::new(raw.viewport.cols, raw.viewport.rows)
  grid.put_str(0, 0, "Count: " + self.count.to_string())
  let draw = [
    @spec.DrawCmd::Circle(cx=200.0, cy=60.0, r=10.0, fill=None, stroke=None),
  ]
  @spec.Frame::new(raw.viewport, draw~, cells=Some(grid))
}

///|
test "run_once drives one App across record, svg, and tty backends" {
  let vp = @spec.Viewport::new(320.0, 120.0, cols=40, rows=6)
  let app : CounterApp = { count: 0, }
  let rec = @record.RecordBackend::new(vp)
  let svg_b = @svg.SvgBackend::new(vp)
  let tty_b = @tty.TtyBackend::new(vp)
  let evs = [
    @spec.Event::KeyDown(
      key=@spec.Key::Char('+'),
      mods=@spec.Modifiers::none(),
      repeat=false,
    ),
  ]
  ignore(try! @moonsurf.run_once(app, rec, events=evs))
  ignore(try! @moonsurf.run_once(app, svg_b))
  ignore(try! @moonsurf.run_once(app, tty_b))
  assert_true(rec.last().unwrap().contains("Count: 1"))
  assert_true(
    svg_b.output().contains(">C</text>") && svg_b.output().contains(">1</text>"),
  )
  assert_true(tty_b.last_output().contains("Count: 1"))
}
