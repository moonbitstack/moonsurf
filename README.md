# moonsurf

Unified input events, three-tier display frames (`Semantic` / `Draw2D` / `Pass3D` + `CellGrid`), lowering passes, and zero-I/O backend contracts for MoonBit UI, TUI, plots, and 2D/3D scenes.

## Packages

| Package | Role |
|:--|:--|
| `spec` | `Viewport`, `Event`, `RawInput`, `CellGrid`, `DrawCmd`, `SemanticNode`, `Pass3D`, `Frame`, `App`, `Backend`, `Refused` |
| `lower` | `semantic_to_draw`, `cells_to_draw`, `draw_to_cells`, `flatten` |
| `svg` | Pure-text `<svg>` backend (`SvgBackend`, `render`) |
| `tty` | Zero-I/O differential ANSI + DEC 2026 backend (`TtyBackend`, `diff_ansi`, `parse_ansi_events`) |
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
