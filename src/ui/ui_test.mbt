///|
priv enum TestMsg {
  Log(String)
  Inc
  ToggleDone(Bool)
  SetText(String)
}

///|
test "capture, target, bubble order with stop_propagation and prevent_default" {
  let root_id = @ui.NodeId::new("root")
  let child_id = @ui.NodeId::new("child")
  let phases : Array[@ui.Phase] = []
  let root_cap = @ui.Listener::new(
    @ui.Click,
    fn(ctx, _ev) {
      phases.push(ctx.phase)
      Some(Log("root:capture"))
    },
    phase=@ui.Capture,
  )
  let root_bub = @ui.Listener::new(
    @ui.Click,
    fn(ctx, _ev) {
      phases.push(ctx.phase)
      Some(Log("root:bubble"))
    },
    phase=@ui.Bubble,
  )
  let child_l = @ui.Listener::new(@ui.Click, fn(ctx, _ev) {
    phases.push(ctx.phase)
    ctx.prevent_default()
    Some(Log("child:target"))
  })
  let r1 = @ui.dispatch_path(
    [(root_id, [root_cap, root_bub]), (child_id, [child_l])],
    @ui.Click(child_id),
  )
  assert_eq(phases, [@ui.Capture, @ui.Target, @ui.Bubble])
  assert_eq(r1.default_prevented, true)
  assert_eq(r1.messages.length(), 3)

  // stop_propagation at capture stops target & bubble.
  let stopper = @ui.Listener::new(
    @ui.Click,
    fn(ctx, _ev) {
      ctx.stop_propagation()
      Some(Log("stopped"))
    },
    phase=@ui.Capture,
  )
  let r2 = @ui.dispatch_path(
    [(root_id, [stopper, root_bub]), (child_id, [child_l])],
    @ui.Click(child_id),
  )
  assert_eq(r2.messages.length(), 1)
}

///|
test "four-state theme resolution (System, Light, Dark, Scheduled)" {
  let sys = @ui.Theme::default(mode=@spec.System)
  assert_eq(
    sys.resolve(system_dark=false).bg.rgb8() == @ui.Palette::light().bg.rgb8(),
    true,
  )
  assert_eq(
    sys.resolve(system_dark=true).bg.rgb8() == @ui.Palette::dark().bg.rgb8(),
    true,
  )

  let sched = @ui.Theme::default(
    mode=@spec.Scheduled(light_hour=7, dark_hour=19),
  )
  assert_eq(
    sched.resolve(hour=12).bg.rgb8() == @ui.Palette::light().bg.rgb8(),
    true,
  )
  assert_eq(
    sched.resolve(hour=22).bg.rgb8() == @ui.Palette::dark().bg.rgb8(),
    true,
  )
}

///|
priv struct CounterModel {
  count : Int32
  done : Bool
  name : String
  events : Array[String]
}

///|
fn update_counter(m : CounterModel, msg : TestMsg) -> CounterModel {
  match msg {
    Inc => { ..m, count: m.count + 1, }
    ToggleDone(v) => { ..m, done: v, }
    SetText(s) => { ..m, name: s, }
    Log(s) => {
      let next = m.events.copy()
      next.push(s)
      { ..m, events: next, }
    }
  }
}

///|
fn view_counter(m : CounterModel) -> @ui.Node[TestMsg] {
  @ui.panel("app", "Unified App", [
    @ui.button("btn", "Add (\{m.count})")
    .on_click_msg(Inc)
    .on_focus(Log("btn:focus"))
    .on_blur(Log("btn:blur")),
    @ui.checkbox("chk", "Done", checked=m.done).on_toggle(fn(v) {
      ToggleDone(v)
    }),
    @ui.input("inp", m.name).on_change(fn(s) { SetText(s) }),
  ])
}

///|
test "one unified runtime runs identically on PixelEngine+Svg and CellEngine+Tty" {
  let keymap = @ui.KeyMap::new().bind(
    @ui.Shortcut::new(
      @spec.Key::Char('k'),
      mods=@spec.Modifiers::new(ctrl=true),
    ),
    Inc,
  )
  let init : CounterModel = { count: 0, done: false, name: "a", events: [], }
  let rt_px = @ui.Runtime::new(
    init,
    update_counter,
    view_counter,
    engine=@ui.PixelEngine::new(),
    keymap~,
  )
  let rt_tty = @ui.Runtime::new(
    init,
    update_counter,
    view_counter,
    engine=@ui.CellEngine::new(),
    keymap~,
  )
  let vp = @spec.Viewport::new(400.0, 240.0, cols=40, rows=12)
  let svg = @svg.SvgBackend::new(vp)
  let tty = @tty.TtyBackend::new(vp)

  // Step 1: Tab -> btn focused, Space -> Inc, Tab -> chk focused, Space -> ToggleDone(true),
  // Tab -> inp focused, Text("b") -> SetText("ab"), Ctrl+k -> Inc
  let evs : Array[@spec.Event] = [
    @spec.KeyDown(key=@spec.Tab, mods=@spec.Modifiers::none(), repeat=false),
    @spec.KeyDown(key=@spec.Space, mods=@spec.Modifiers::none(), repeat=false),
    @spec.KeyDown(key=@spec.Tab, mods=@spec.Modifiers::none(), repeat=false),
    @spec.KeyDown(key=@spec.Space, mods=@spec.Modifiers::none(), repeat=false),
    @spec.KeyDown(key=@spec.Tab, mods=@spec.Modifiers::none(), repeat=false),
    @spec.Text("b"),
    @spec.KeyDown(
      key=@spec.Key::Char('k'),
      mods=@spec.Modifiers::new(ctrl=true),
      repeat=false,
    ),
  ]
  let f_px = @spec.App::step(rt_px, @spec.RawInput::new(vp, events=evs))
  let f_tty = @spec.App::step(rt_tty, @spec.RawInput::new(vp, events=evs))
  try! @spec.Backend::present(svg, f_px)
  try! @spec.Backend::present(tty, f_tty)

  assert_eq(rt_px.model().count, 2)
  assert_eq(rt_tty.model().count, 2)
  assert_eq(rt_px.model().done, true)
  assert_eq(rt_tty.model().done, true)
  assert_eq(rt_px.model().name, "ab")
  assert_eq(rt_tty.model().name, "ab")
  assert_eq(rt_px.model().events, ["btn:focus", "btn:blur"])
  assert_eq(rt_tty.model().events, ["btn:focus", "btn:blur"])
  assert_true(svg.output().contains("<svg"))
  assert_true(tty.last_output().contains("Add (2)"))
}

///|
test "immediate Ui builder compiles into unified Node tree" {
  let builder : @ui.Ui[TestMsg] = @ui.Ui::new(id="imm")
  builder.panel("p", "Panel", fn(u) {
    u.button("b", "Go", Inc)
    u.checkbox("c", "Ok", true, fn(v) { ToggleDone(v) })
  })
  let tree = builder.finish()
  assert_eq(tree.children.length(), 1)
  assert_eq(tree.children[0].children.length(), 2)
}

///|
priv struct GaugeWidget {
  value : Double
}

///|
impl @ui.Widget for GaugeWidget with fn widget_name(_self) {
  "gauge"
}

///|
impl @ui.Widget for GaugeWidget with fn measure(_self, _line_height) {
  (120.0, 24.0)
}

///|
impl @ui.Widget for GaugeWidget with fn draw_pixel(
  self,
  bounds,
  palette,
  _focused,
  _hovered,
) {
  [
    @spec.DrawCmd::Rect(
      rect=bounds,
      radius=4.0,
      fill=Some(@spec.Fill::Solid(palette.accent)),
      stroke=None,
    ),
    @spec.DrawCmd::TextRun(
      x=bounds.origin.x.to_double() + 4.0,
      y=bounds.origin.y.to_double() + 16.0,
      text="G:\{self.value}",
      size=12.0,
      font="sans",
      color=palette.accent_fg,
      align=@spec.Start,
    ),
  ]
}

///|
impl @ui.Widget for GaugeWidget with fn draw_cells(
  self,
  grid,
  x,
  y,
  w,
  h,
  palette,
  _focused,
  _hovered,
) {
  if w > 0 && h > 0 {
    grid.put_str(
      x,
      y,
      "[G:\{self.value}]",
      style=@spec.CellStyle::new(fg=Some(palette.accent), bg=Some(palette.bg)),
    )
  }
}

///|
impl @ui.Widget for GaugeWidget with fn semantic(
  self,
  id,
  bounds,
  focused,
  disabled,
) {
  @spec.SemanticNode::new(
    id.value(),
    @spec.Role::Custom("gauge"),
    bounds,
    label="gauge",
    value="\{self.value}",
    focused~,
    disabled~,
  )
}

///|
test "open Widget seam renders across PixelEngine and CellEngine" {
  let w : GaugeWidget = { value: 0.75, }
  let rt_px = @ui.Runtime::new(
    0,
    fn(m, _msg : Int32) { m + 1 },
    fn(_) { @ui.custom("g1", w, focusable=true).on_click_msg(1) },
    engine=@ui.PixelEngine::new(),
  )
  let rt_tty = @ui.Runtime::new(
    0,
    fn(m, _msg : Int32) { m + 1 },
    fn(_) { @ui.custom("g1", w, focusable=true).on_click_msg(1) },
    engine=@ui.CellEngine::new(),
  )
  let vp = @spec.Viewport::new(200.0, 60.0, cols=20, rows=4)
  let f_px = @spec.App::step(rt_px, @spec.RawInput::new(vp))
  let f_tty = @spec.App::step(rt_tty, @spec.RawInput::new(vp))
  assert_eq(f_px.semantic[0].role, @spec.Role::Custom("gauge"))
  assert_eq(f_px.draw.length(), 3)
  let tty = @tty.TtyBackend::new(vp)
  try! @spec.Backend::present(tty, f_tty)
  assert_true(tty.last_output().contains("[G:0.75]"))

  // Touch down on custom widget triggers activation.
  ignore(
    @spec.App::step(
      rt_px,
      @spec.RawInput::new(vp, events=[
        @spec.Touch(
          id=1,
          kind=@spec.Down,
          x=10.0,
          y=10.0,
          pressure=0.8,
          mods=@spec.Modifiers::none(),
        ),
      ]),
    ),
  )
  assert_eq(rt_px.model(), 1)
}

///|
test "IME preedit/commit and FileDrop dispatch in Runtime" {
  let init : CounterModel = { count: 0, done: false, name: "hi", events: [], }
  let rt = @ui.Runtime::new(
    init,
    update_counter,
    fn(m) {
      @ui.col("root", [
        @ui.input("inp", m.name)
        .on_change(fn(s) { SetText(s) })
        .on_ime_preedit(fn(_ctx, txt, _s, _e) { Some(Log("pre:" + txt)) })
        .on_file_drop(fn(_ctx, paths, _x, _y) {
          Some(Log("drop:" + paths.join(",")))
        }),
      ])
    },
    engine=@ui.PixelEngine::new(),
  )
  let vp = @spec.Viewport::new(300.0, 100.0)
  ignore(
    @spec.App::step(
      rt,
      @spec.RawInput::new(vp, events=[
        @spec.KeyDown(key=@spec.Tab, mods=@spec.Modifiers::none(), repeat=false),
        @spec.ImePreedit(text="ni", cursor_start=0, cursor_end=2),
        @spec.ImeCommit("你好"),
        @spec.FileDrop(paths=["a.png"], x=10.0, y=10.0),
      ]),
    ),
  )
  assert_eq(rt.model().name, "hi你好")
  assert_eq(rt.model().events, ["pre:ni", "drop:a.png"])
}
