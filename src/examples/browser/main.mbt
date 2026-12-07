///|
priv enum Msg {
  Mint
  ToggleSync(Bool)
  Retitle(String)
  ShiftRatio(Double)
}

///|
priv struct SanctuaryModel {
  edition : Int32
  sync_lock : Bool
  inscription : String
  relief_depth : Double
}

///|
let state_ref : Ref[SanctuaryModel] = {
  val: {
    edition: 3,
    sync_lock: true,
    inscription: "Sanctuary Vault",
    relief_depth: 0.64,
  },
}

///|
let prev_grid_ref : Ref[@spec.CellGrid?] = { val: None, }

///|
let focus_idx_ref : Ref[Int32] = { val: 0, }

///|
let theme_dark_ref : Ref[Bool] = { val: false, }

///|
fn update(m : SanctuaryModel, msg : Msg) -> SanctuaryModel {
  match msg {
    Mint => { ..m, edition: m.edition + 1, }
    ToggleSync(v) => { ..m, sync_lock: v, }
    Retitle(s) =>
      { ..m, inscription: if s == "" { "Untitled Relief" } else { s }, }
    ShiftRatio(r) => {
      let clamped = if r < 0.1 { 0.1 } else if r > 1.0 { 1.0 } else { r }
      { ..m, relief_depth: clamped, }
    }
  }
}

///|
fn view(m : SanctuaryModel) -> @ui.Node[Msg] {
  let sync_tag = if m.sync_lock { "DEC-2026 SYNC" } else { "RAW STREAM" }
  @ui.panel("apse", "\{m.inscription} · Plinth #\{m.edition}", [
    @ui.row("toolbar", [
      @ui.button("carve", "Carve Relief (+1)").on_click_msg(Mint),
      @ui.badge("mode", sync_tag),
    ]),
    @ui.checkbox("sync", "Atomic Frame Lock", checked=m.sync_lock).on_toggle(fn(
      v,
    ) {
      ToggleSync(v)
    }),
    @ui.input("title", m.inscription, placeholder="Vault inscription").on_change(fn(
        s,
      ) {
        Retitle(s)
      },
    ),
    @ui.progress("depth", m.relief_depth, label="Chisel Depth"),
  ])
}

///|
fn build_runtime(
  engine : &@ui.LayoutEngine,
  dark : Bool,
) -> @ui.Runtime[SanctuaryModel, Msg] {
  let mode = if dark { @spec.ThemeMode::Dark } else { @spec.ThemeMode::Light }
  let keymap = @ui.KeyMap::new().bind(
    @ui.Shortcut::new(
      @spec.Key::Char('k'),
      mods=@spec.Modifiers::new(ctrl=true),
    ),
    Mint,
  )
  let rt = @ui.Runtime::new(
    state_ref.val,
    update,
    view,
    engine~,
    keymap~,
    theme=@ui.Theme::default(mode~),
  )
  let tabs = focus_idx_ref.val
  let mut i = 0
  let vp = @spec.Viewport::new(440.0, 236.0, cols=46, rows=12)
  let sink = @record.RecordBackend::new(vp)
  while i <= tabs {
    ignore(
      @moonsurf.run_once(rt, sink, events=[
        @spec.KeyDown(key=@spec.Tab, mods=@spec.Modifiers::none(), repeat=false),
      ]) catch {
        _ => @spec.Frame::new(vp)
      },
    )
    i = i + 1
  }
  rt
}

///|
fn grid_to_plain(grid : @spec.CellGrid) -> String {
  let buf = StringBuilder()
  let mut r = 0
  while r < grid.rows {
    if r > 0 {
      buf.write_char('\n')
    }
    let mut c = 0
    while c < grid.cols {
      match grid.get(c, r) {
        Some(cell) =>
          if cell.width > 0 {
            buf.write_string(if cell.glyph == "" { " " } else { cell.glyph })
          }
        None => buf.write_char(' ')
      }
      c = c + 1
    }
    r = r + 1
  }
  buf.to_string()
}

///|
#export_name("dispatch_action")
pub fn dispatch_action(action : String, arg : String, dark : Bool) -> String {
  theme_dark_ref.val = dark
  let mut route_trace = "Idle -> Present(Semantic, Draw2D, CellGrid)"
  match action {
    "carve" => {
      state_ref.val = update(state_ref.val, Mint)
      route_trace = "Capture(apse -> toolbar) -> Target(carve) -> Bubble(toolbar -> apse) -> Msg::Mint"
    }
    "toggle_sync" => {
      let next = !state_ref.val.sync_lock
      state_ref.val = update(state_ref.val, ToggleSync(next))
      route_trace = "Capture(apse) -> Target(sync) -> Bubble(apse) -> Msg::ToggleSync(\{next})"
    }
    "retitle" => {
      state_ref.val = update(state_ref.val, Retitle(arg))
      route_trace = "Capture(apse) -> Target(title) -> Bubble(apse) -> Msg::Retitle"
    }
    "depth_up" => {
      let next = if state_ref.val.relief_depth >= 0.92 {
        0.24
      } else {
        state_ref.val.relief_depth + 0.16
      }
      state_ref.val = update(state_ref.val, ShiftRatio(next))
      route_trace = "Capture(apse) -> Target(depth) -> Bubble(apse) -> Msg::ShiftRatio"
    }
    "tab_next" => {
      focus_idx_ref.val = (focus_idx_ref.val + 1) % 3
      route_trace = "FocusRing::next(Tab) -> Focus(slot #\{focus_idx_ref.val + 1})"
    }
    "shortcut_k" => {
      state_ref.val = update(state_ref.val, Mint)
      route_trace = "KeyMap::match(Ctrl+K) -> Msg::Mint (bypass pointer hit-test)"
    }
    "re_present" =>
      route_trace = "Idempotent re-present -> tty::diff_ansi emits 0 bytes on unchanged CellGrid"
    _ => ()
  }

  let vp = @spec.Viewport::new(440.0, 236.0, cols=46, rows=12)
  let gui = build_runtime(@ui.PixelEngine::new(), dark)
  let tui = build_runtime(@ui.CellEngine::new(), dark)

  let svg_b = @svg.SvgBackend::new(vp)
  let rec_b = @record.RecordBackend::new(vp)
  ignore(@moonsurf.run_once(gui, svg_b) catch { _ => @spec.Frame::new(vp) })
  ignore(@moonsurf.run_once(gui, rec_b) catch { _ => @spec.Frame::new(vp) })

  let palette = if dark { @ui.Palette::dark() } else { @ui.Palette::light() }
  let (cell_frame, _) = @ui.LayoutEngine::render(
    @ui.CellEngine::new(),
    view(tui.model()).to_render(),
    vp,
    palette,
    tui.focused(),
    None,
  )
  let grid = match cell_frame.cells {
    Some(g) => g
    None => @spec.CellGrid::new(46, 12)
  }
  let ansi_delta = @tty.diff_ansi(prev_grid_ref.val, grid)
  prev_grid_ref.val = Some(grid)

  let snap = rec_b.last().unwrap_or("")
  let snap_lines = snap.split("\n").count()
  let focused_name = match gui.focused() {
    Some(id) => id.0
    None => "carve"
  }
  let json : Json = {
    "svg": Json::string(svg_b.output()),
    "ttyPlain": Json::string(grid_to_plain(grid)),
    "ansiBytes": Json::number(ansi_delta.length().to_double()),
    "snapshotLines": Json::number(snap_lines.to_double()),
    "focused": Json::string(focused_name),
    "trace": Json::string(route_trace),
    "edition": Json::number(state_ref.val.edition.to_double()),
    "syncLock": Json::boolean(state_ref.val.sync_lock),
    "depth": Json::number((state_ref.val.relief_depth * 100.0).round()),
  }
  json.stringify()
}
