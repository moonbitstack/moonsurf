---
name: moonsurf
description: Use when building UI, TUI, chart, or 2D/3D scene applications or host backends against moonbitstack/moonsurf's unified Event, three-tier Frame, lowering passes, and zero-I/O SVG/TTY/Record backends.
---

# moonsurf

Zero-I/O, four-target surface waist decoupling MoonBit frontends (`moonegui`, `moonetui`, `moonplot`, `moongame`) from display hosts (`moonpane`, `moonapp`, `moongfx`, `svg`, `tty`).

## Quick Start

```moonbit
let vp = @spec.Viewport::new(400.0, 160.0, cols=40, rows=8)
let tty = @tty.TtyBackend::new(vp)
let grid = @spec.CellGrid::new(40, 8)
grid.put_str(2, 1, "moonsurf")
let frame = @spec.Frame::new(vp, cells=Some(grid))
try! @spec.Backend::present(tty, frame)
ignore(tty.last_output())
```
