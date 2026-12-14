<div align="center">

<img src="docs/assets/logo.svg" alt="moonsurf" width="84" height="84" />

<h1>moonsurf</h1>

<p><b>One frame, three tiers, every surface.</b><br>
The zero-I/O display and interaction waist for MoonBit: semantic trees, two-dimensional
primitives and three-dimensional passes behind one contract, with SVG, ANSI terminal and
snapshot backends that agree byte for byte on all four targets.</p>

<p>
<a href="https://moonbitstack.github.io/moonsurf/">Home</a> ·
<a href="https://moonbitstack.github.io/moonsurf/guide.html">Guide</a> ·
<a href="https://moonbitstack.github.io/moonsurf/api.html">API</a> ·
<a href="https://mooncakes.io/docs/moonbitstack/moonsurf">mooncakes</a> ·
<a href="https://github.com/moonbitstack/moonsurf">GitHub</a>
</p>

</div>

```bash
moon add moonbitstack/moonsurf
```

## What it does

A view should not know what draws it. `moonsurf` names the three things a view can say —
a semantic tree with roles and focus order, resolution-independent drawing commands, and a
three-dimensional pass — and the one thing a backend must do: take a frame and present it.
Everything between them is a pure function, so the same frame can be tested, recorded, and
replayed without a screen.

- **Events** arrive as raw input and are routed capture → target → bubble, with one focus
  ring, one key map and a four-state theme shared by every engine.
- **Tiers** degrade automatically: a semantic tree lowers to drawing commands, drawing
  commands rasterise into a character grid, and a grid lifts back into vectors.
- **Backends** are trait objects. SVG text, differential ANSI, and deterministic snapshots
  ship here; browsers, windows, GPU pipelines and PDF printers implement the same trait.

## Packages

| Package | Role |
|:--:|:--|
| `spec` | `Viewport`, four-state `ThemeMode`, `Event`, `RawInput`, `CellGrid`, `DrawCmd`, `SemanticNode`, `Pass3D`, `Frame`, `A11yTree`, BiDi `TextSelection`/`selection_rects` (`moonfont/parley`), `App`, `Backend`, `Refused` |
| `ui` | Unified GUI/TUI kernel: `NodeId`, `FocusRing`, `Palette`/`Theme`/`Style`, capture/target/bubble `UiEvent` + `EventCtx`, `KeyMap`, `Node[Msg]`, `Runtime[Model, Msg]`, `PixelEngine`, `CellEngine`, immediate `Ui[Msg]` |
| `lower` | `semantic_to_draw`, `cells_to_draw`, `draw_to_cells`, `flatten` |
| `svg` | Pure-text `<svg>` backend (`SvgBackend`, `render`) |
| `tty` | Zero-I/O differential ANSI + DEC 2026 atomic-flush backend (`TtyBackend`, `diff_ansi`, `parse_ansi_events`) |
| `record` | Deterministic 1/64-quantized snapshot and structural diff backend (`RecordBackend`, `snapshot`, `diff`) |
| `store` | Synchronous unidirectional state store with undo, redo and a `Storage` hook |
| `laws` | Formal proof-checked cell-grid, offset-clamp, selection, and focus-ring invariants (`moon prove`) |

## A first frame

A viewport carries pixel size and character-cell size together, so one frame fits a vector
surface, a recorder or a terminal grid. Present the same frame twice and the bytes are equal.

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

## One update, two engines

Write `update` and `view` once. Swap `PixelEngine` for `CellEngine` and the same model, the
same focus ring and the same key map drive a graphical surface or a terminal grid.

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

## Where it sits

| Above (`Frame`) | This package | Below (`Backend`) |
|:--|:--|:--|
| Terminal and desktop widget kits, plotting, forms, 2D games, 3D scenes | `spec` · `ui` · `lower` · `svg` · `tty` · `record` · `store` | HTML DOM, Canvas, native windows, GPU pipelines, SVG files, PDF, terminals |

## Conformance

- **Cross-target determinism**: `src/examples/a11y_bidi` runs in CI on both `native` and `js`, asserting byte-for-byte identical `A11yTree` JSON and `moonfont/parley` UAX #9 BiDi visual-order / selection-rect output.
- **Formal invariants**: `src/laws` is verified with `moon prove` + `z3` in CI.

## Targets

`wasm`, `wasm-gc`, `js` and `native` build and test the same code. Nothing in the library
reads the clock, the file system or the environment; time and randomness are passed in.

## License

Apache-2.0.
