<div align="center">

<img src="docs/assets/logo.svg" alt="moonsurf" width="76" height="76" />

<h1>moonsurf</h1>

<p><b>Zero-I/O unified surface, display frame, and interaction waist for MoonBit.</b><br>
Three-tier frames (<code>Semantic</code> · <code>Draw2D</code> · <code>Pass3D</code> + <code>CellGrid</code>), capture-to-bubble routing, pure lowering passes, and deterministic SVG, ANSI TTY, and snapshot backends across all four targets.</p>

<p>
<a href="https://moonbitstack.github.io/moonsurf/">Home</a> ·
<a href="https://moonbitstack.github.io/moonsurf/guide.html">Guide</a> ·
<a href="https://moonbitstack.github.io/moonsurf/api.html">API</a> ·
<a href="https://mooncakes.io/docs/moonbitstack/moonsurf">mooncakes</a>
</p>

</div>

```bash
moon add moonbitstack/moonsurf
```

## Packages

| Package | Role |
|:--:|:--|
| `spec` | `Viewport`, four-state `ThemeMode`, `Event`, `RawInput`, `CellGrid`, `DrawCmd`, `SemanticNode`, `Pass3D`, `Frame`, `App`, `Backend`, `Refused` |
| `ui` | Unified GUI/TUI kernel: `NodeId`, `FocusRing`, `Palette`/`Theme`/`Style`, capture/target/bubble `UiEvent` + `EventCtx`, `KeyMap`, `Node[Msg]`, `Runtime[Model, Msg]`, `PixelEngine`, `CellEngine`, immediate `Ui[Msg]` |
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
    fill=Some(@spec.Fill::Solid(@moonrgba.Color::rgb(125, 95, 62))),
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
