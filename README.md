# moonsurf

Unified input events, three-tier display frames (`Semantic` / `Draw2D` / `Pass3D` + `CellGrid`), unified GUI/TUI interaction & view contracts (`ui`), lowering passes, and zero-I/O backend contracts for MoonBit UI, TUI, plots, and 2D/3D scenes.

## Packages

| Package | Role |
|:--|:--|
| `spec` | `Viewport`, four-state `ThemeMode`, `Event`, `RawInput`, `CellGrid`, `DrawCmd`, `SemanticNode`, `Pass3D`, `Frame`, `App`, `Backend`, `Refused` |
| `ui` | Zero-baggage unified GUI/TUI layer: `NodeId`, `FocusRing`, `Palette`/`Theme`/`Style`, capture/target/bubble `UiEvent` + `EventCtx`, `KeyMap`, `Node[Msg]`, `Runtime[Model, Msg]`, `PixelEngine`, `CellEngine`, immediate `Ui[Msg]` |
| `lower` | `semantic_to_draw`, `cells_to_draw`, `draw_to_cells`, `flatten` |
| `svg` | Pure-text `<svg>` backend (`SvgBackend`, `render`) |
| `tty` | Zero-I/O differential ANSI + DEC 2026 atomic-flush backend (`TtyBackend`, `diff_ansi`, `parse_ansi_events`) |
| `record` | Deterministic 1/64-quantized snapshot & structural diff backend (`RecordBackend`, `snapshot`, `diff`) |
| `store` | Synchronous unidirectional state store with undo/redo & `Storage` hook |

## Quick Start

```moonbit
let vp = @spec.Viewport::new(320.0, 120.0, cols=40, rows=6)
let rec = @record.RecordBackend::new(vp)
let svg_b = @svg.SvgBackend::new(vp)
let frame = @spec.Frame::new(vp, draw=[
  @spec.DrawCmd::Circle(
    cx=60.0,
    cy=60.0,
    r=24.0,
    fill=Some(@spec.Fill::Solid(@moonrgba.Color::rgb(64, 156, 255))),
    stroke=None,
  ),
])
try! @spec.Backend::present(rec, frame)
try! @spec.Backend::present(svg_b, frame)
ignore(svg_b.output())
```

## Unified GUI / TUI Runtime

```moonbit
test {
  let rt = @ui.Runtime::new(
    0,
    fn(n, d) { n + d },
    fn(n) { @ui.button("inc", "Count=\{n}").on_click_msg(1) },
    engine=@ui.CellEngine::new(),
  )
  let vp = @spec.Viewport::new(200.0, 80.0, cols=20, rows=4)
  let tty = @tty.TtyBackend::new(vp)
  ignore(
    try! @moonsurf.run_once(rt, tty, events=[
      @spec.KeyDown(key=@spec.Tab, mods=@spec.Modifiers::none(), repeat=false),
      @spec.KeyDown(key=@spec.Space, mods=@spec.Modifiers::none(), repeat=false),
    ]),
  )
  assert_eq(rt.model(), 1)
}
```
