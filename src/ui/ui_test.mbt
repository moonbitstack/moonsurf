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
