///|
priv enum AppMsg {
  Inc
  ToggleAuto(Bool)
  Rename(String)
}

///|
priv struct AppModel {
  count : Int32
  auto_sync : Bool
  label : String
}

///|
fn update(m : AppModel, msg : AppMsg) -> AppModel {
  match msg {
    Inc => { ..m, count: m.count + 1, }
    ToggleAuto(v) => { ..m, auto_sync: v, }
    Rename(s) => { ..m, label: s, }
  }
}

///|
fn view(m : AppModel) -> @ui.Node[AppMsg] {
  @ui.panel("root", "MoonSurf Unified GUI/TUI", [
    @ui.heading("title", "\{m.label} (#\{m.count})"),
    @ui.row("controls", [
      @ui.button("add", "Increment").on_click_msg(Inc),
      @ui.switch_("auto", checked=m.auto_sync).on_toggle(fn(v) { ToggleAuto(v) }),
    ]),
    @ui.input("name", m.label, placeholder="app name").on_change(fn(s) {
      Rename(s)
    }),
    @ui.progress("prog", m.count.to_double() / 10.0, label="goal"),
  ])
}

///|
fn main {
  let keymap = @ui.KeyMap::new().bind(
    @ui.Shortcut::new(
      @spec.Key::Char('k'),
      mods=@spec.Modifiers::new(ctrl=true),
    ),
    Inc,
  )
  let init : AppModel = { count: 0, auto_sync: false, label: "node", }
  let gui = @ui.Runtime::new(
    init,
    update,
    view,
    engine=@ui.PixelEngine::new(),
    keymap~,
  )
  let tui = @ui.Runtime::new(
    init,
    update,
    view,
    engine=@ui.CellEngine::new(),
    keymap~,
  )

  let vp = @spec.Viewport::new(480.0, 280.0, cols=48, rows=12)
  let svg_b = @svg.SvgBackend::new(vp)
  let tty_b = @tty.TtyBackend::new(vp)

  let events : Array[@spec.Event] = [
    @spec.KeyDown(key=@spec.Tab, mods=@spec.Modifiers::none(), repeat=false),
    @spec.KeyDown(key=@spec.Space, mods=@spec.Modifiers::none(), repeat=false),
    @spec.KeyDown(key=@spec.Tab, mods=@spec.Modifiers::none(), repeat=false),
    @spec.KeyDown(key=@spec.Space, mods=@spec.Modifiers::none(), repeat=false),
    @spec.KeyDown(key=@spec.Tab, mods=@spec.Modifiers::none(), repeat=false),
    @spec.Text("-1"),
    @spec.KeyDown(
      key=@spec.Key::Char('k'),
      mods=@spec.Modifiers::new(ctrl=true),
      repeat=false,
    ),
  ]

  ignore(@moonsurf.run_once(gui, svg_b, events~) catch { _ => panic() })
  ignore(@moonsurf.run_once(tui, tty_b, events~) catch { _ => panic() })

  let gm = gui.model()
  let tm = tui.model()
  println(
    "unified match=\{gm.count == tm.count && gm.auto_sync == tm.auto_sync && gm.label == tm.label} count=\{gm.count} auto=\{gm.auto_sync} label=\{gm.label}",
  )
  println(
    "svg bytes=\{svg_b.output().length()} tty bytes=\{tty_b.last_output().length()}",
  )
}
