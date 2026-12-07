///|
priv enum Tier {
  Semantic
  Draw2D
  Pass3d
}

///|
priv enum Msg {
  Mint
  ToggleSync(Bool)
  Retitle(String)
  ShiftRatio(Double)
  ChooseTier(Tier)
}

///|
priv struct SanctuaryModel {
  edition : Int32
  sync_lock : Bool
  inscription : String
  relief_depth : Double
  tier : Tier
}

///|
let state_ref : Ref[SanctuaryModel] = {
  val: {
    edition: 3,
    sync_lock: true,
    inscription: "Sanctuary Vault",
    relief_depth: 0.64,
    tier: Semantic,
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
    ChooseTier(t) => { ..m, tier: t, }
  }
}

///|
/// The bench is drawn in the same plaster palette as the page it sits on, so the
/// compiled output reads as another carved member rather than a pasted widget.
fn stucco_palette(dark : Bool) -> @ui.Palette {
  if dark {
    {
      bg: @moonrgba.Color::rgb(19, 17, 9),
      surface: @moonrgba.Color::rgb(26, 23, 18),
      surface_alt: @moonrgba.Color::rgb(43, 39, 32),
      border: @moonrgba.Color::rgb(74, 65, 54),
      text: @moonrgba.Color::rgb(237, 228, 211),
      muted: @moonrgba.Color::rgb(162, 149, 127),
      accent: @moonrgba.Color::rgb(203, 170, 123),
      accent_fg: @moonrgba.Color::rgb(23, 21, 15),
      success: @moonrgba.Color::rgb(150, 168, 122),
      warning: @moonrgba.Color::rgb(203, 170, 123),
      danger: @moonrgba.Color::rgb(190, 122, 96),
      focus_ring: @moonrgba.Color::rgb(216, 184, 135),
    }
  } else {
    {
      bg: @moonrgba.Color::rgb(232, 224, 210),
      surface: @moonrgba.Color::rgb(233, 223, 205),
      surface_alt: @moonrgba.Color::rgb(214, 199, 176),
      border: @moonrgba.Color::rgb(196, 181, 158),
      text: @moonrgba.Color::rgb(50, 43, 34),
      muted: @moonrgba.Color::rgb(120, 106, 86),
      accent: @moonrgba.Color::rgb(122, 90, 52),
      accent_fg: @moonrgba.Color::rgb(251, 246, 234),
      success: @moonrgba.Color::rgb(96, 112, 70),
      warning: @moonrgba.Color::rgb(158, 118, 58),
      danger: @moonrgba.Color::rgb(143, 74, 54),
      focus_ring: @moonrgba.Color::rgb(168, 139, 94),
    }
  }
}

///|
fn view(m : SanctuaryModel) -> @ui.Node[Msg] {
  let sync_tag = if m.sync_lock { "locked" } else { "raw" }
  let tier_line = match m.tier {
    Semantic => "I · semantic tree resolved before paint"
    Draw2D => "II · draw2d commands ready for any surface"
    Pass3d => "III · pass3d slot and character grid"
  }
  let accented = @ui.Style::default().with_fg(
    stucco_palette(theme_dark_ref.val).accent,
  )
  @ui.panel("apse", "\{m.inscription} · plinth #\{m.edition}", [
    @ui.heading("tier-line", tier_line, level=2, style=accented),
    @ui.text("line-sync", "atomic frame lock: \{sync_tag}"),
    @ui.text(
      "line-depth",
      "chisel depth: \{(m.relief_depth * 100.0).round().to_int()}%",
    ),
    @ui.text("line-slots", "focus slots: 3 · keymap: ctrl+k"),
    @ui.text("line-cells", "cell grid: 46 × 14 · diff: dec-2026"),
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
  let rt = @ui.Runtime::new(state_ref.val, update, view, engine~, keymap~, theme=@ui.Theme::{
    mode,
    light: stucco_palette(false),
    dark: stucco_palette(true),
  })
  let tabs = focus_idx_ref.val
  let mut i = 0
  let vp = viewport()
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
fn viewport() -> @spec.Viewport {
  @spec.Viewport::new(460.0, 300.0, cols=46, rows=14)
}

///|
/// One widget, one plate. The reference pixel engine stacks several children in a
/// panel with plates that overlap, so the specimen wall presents a single child
/// per frame instead: each plate is a real frame from the same runtime.
fn specimen_view(name : String) -> @ui.Node[Msg] {
  let m = state_ref.val
  let boxed : Double? = Some(332.0)
  let compact : Double? = Some(168.0)
  let inset = @ui.EdgeInsets::xy(14.0, 4.0)
  let pal = stucco_palette(theme_dark_ref.val)
  let slotted = @ui.Style::default()
    .with_size(width=Some(332.0), height=Some(40.0))
    .with_padding(inset)
    .with_bg(pal.surface_alt)
  let plate = @ui.Style::default()
    .with_size(width=boxed, height=Some(40.0))
    .with_padding(inset)
  let tabs_style : @ui.Style = @ui.Style::default()
    .with_size(width=Some(332.0), height=Some(40.0))
    .with_padding(inset)
    .with_bg(pal.surface_alt)
  let children : Array[@ui.Node[Msg]] = match name {
    "button" =>
      [
        @ui.button("spec-button", "Carve relief", style=plate).on_click_msg(
          Mint,
        ),
      ]
    "checkbox" =>
      [
        @ui.checkbox(
          "spec-check",
          "Atomic frame lock",
          checked=m.sync_lock,
          style=slotted,
        ).on_toggle(fn(v) { ToggleSync(v) }),
      ]
    "input" =>
      [
        @ui.input(
          "spec-input",
          m.inscription,
          placeholder="Vault inscription",
          style=slotted,
        ),
      ]
    "progress" =>
      [
        @ui.progress(
          "spec-progress",
          m.relief_depth,
          label="Chisel depth",
          style=slotted,
        ),
      ]
    "tabs" =>
      [
        @ui.tabs(
          "spec-tabs",
          ["Semantic", "Draw2D", "Pass3D"],
          active=match m.tier {
            Semantic => 0
            Draw2D => 1
            Pass3d => 2
          },
          style=tabs_style,
        ),
      ]
    "badge" =>
      [
        @ui.badge(
          "spec-badge",
          if m.sync_lock {
            "DEC-2026 SYNC"
          } else {
            "RAW STREAM"
          },
          style=@ui.Style::default()
            .with_size(width=compact, height=Some(40.0))
            .with_padding(inset),
        ),
      ]
    _ => [@ui.text("spec-none", "no specimen")]
  }
  @ui.panel(
    "specimen",
    "",
    children,
    style=@ui.Style::default().with_padding(@ui.EdgeInsets::all(14.0)),
  )
}

///|
#export_name("render_specimen")
pub fn render_specimen(name : String, dark : Bool) -> String {
  theme_dark_ref.val = dark
  let mode = if dark { @spec.ThemeMode::Dark } else { @spec.ThemeMode::Light }
  let rt = @ui.Runtime::new(
    state_ref.val,
    update,
    fn(_m) { specimen_view(name) },
    engine=@ui.PixelEngine::new(line_height=34.0),
    theme=@ui.Theme::{
      mode,
      light: stucco_palette(false),
      dark: stucco_palette(true),
    },
  )
  let vp = @spec.Viewport::new(360.0, 124.0, cols=36, rows=5)
  let svg_b = @svg.SvgBackend::new(vp)
  ignore(@moonsurf.run_once(rt, svg_b) catch { _ => @spec.Frame::new(vp) })
  svg_b.output()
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
    "tier" => {
      let next = match arg {
        "draw2d" => Draw2D
        "pass3d" => Pass3d
        _ => Semantic
      }
      state_ref.val = update(state_ref.val, ChooseTier(next))
      route_trace = "Plinth(tier=\{arg}) -> Target(tabs) -> Msg::ChooseTier -> view rebuilds"
    }
    "re_present" =>
      route_trace = "Idempotent re-present -> tty::diff_ansi emits 0 bytes on unchanged CellGrid"
    _ => ()
  }

  let vp = viewport()
  let gui = build_runtime(@ui.PixelEngine::new(), dark)
  let tui = build_runtime(@ui.CellEngine::new(), dark)

  let svg_b = @svg.SvgBackend::new(vp)
  let rec_b = @record.RecordBackend::new(vp)
  ignore(@moonsurf.run_once(gui, svg_b) catch { _ => @spec.Frame::new(vp) })
  ignore(@moonsurf.run_once(gui, rec_b) catch { _ => @spec.Frame::new(vp) })

  let palette = if dark { stucco_palette(true) } else { stucco_palette(false) }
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
    None => @spec.CellGrid::new(46, 14)
  }
  let ansi_delta = @tty.diff_ansi(prev_grid_ref.val, grid)
  prev_grid_ref.val = Some(grid)

  let snap = rec_b.last().unwrap_or("")
  let snap_lines = snap.split("\n").count()
  let focused_name = match gui.focused() {
    Some(id) => id.0
    None => "carve"
  }
  let tier_word = match state_ref.val.tier {
    Semantic => "semantic"
    Draw2D => "draw2d"
    Pass3d => "pass3d"
  }
  let json : Json = {
    "svg": Json::string(svg_b.output()),
    "ttyPlain": Json::string(grid_to_plain(grid)),
    "ansiBytes": Json::number(ansi_delta.length().to_double()),
    "snapshotLines": Json::number(snap_lines.to_double()),
    "focused": Json::string(focused_name),
    "trace": Json::string(route_trace),
    "tier": Json::string(tier_word),
    "edition": Json::number(state_ref.val.edition.to_double()),
    "syncLock": Json::boolean(state_ref.val.sync_lock),
    "depth": Json::number((state_ref.val.relief_depth * 100.0).round()),
  }
  json.stringify()
}
