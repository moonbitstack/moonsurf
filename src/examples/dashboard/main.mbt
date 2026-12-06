///|
struct Dashboard {
  label : String
}

///|
impl @spec.App for Dashboard with fn step(self, raw) {
  let card = @spec.SemanticNode::new(
    "panel",
    @spec.Role::Container,
    @moonmath.Rect::from_xywh(16.0, 16.0, 360.0, 88.0),
    label=self.label,
    style=@spec.SemStyle::new(
      bg=Some(@moonrgba.Color::rgb(28, 34, 48)),
      fg=Some(@moonrgba.Color::rgb(236, 240, 248)),
      border=Some(@moonrgba.Color::rgb(72, 132, 232)),
      border_width=1.5,
      radius=8.0,
    ),
  )
  @spec.Frame::new(raw.viewport, semantic=[card])
}

///|
fn main {
  let vp = @spec.Viewport::new(400.0, 140.0, cols=50, rows=8)
  let app : Dashboard = { label: "moonsurf ready", }
  let rec = @record.RecordBackend::new(vp)
  let svg_b = @svg.SvgBackend::new(vp)
  let tty_b = @tty.TtyBackend::new(vp)
  try! (@moonsurf.run_once(app, rec) |> ignore)
  try! (@moonsurf.run_once(app, svg_b) |> ignore)
  try! (@moonsurf.run_once(app, tty_b) |> ignore)
  println("record bytes=" + rec.last().unwrap().length().to_string())
  println("svg bytes=" + svg_b.output().length().to_string())
  println("tty bytes=" + tty_b.last_output().length().to_string())
}
