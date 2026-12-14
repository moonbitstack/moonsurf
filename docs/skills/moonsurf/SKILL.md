---
name: moonsurf
description: "Use moonsurf as the unified zero-I/O visual, input, event-routing, and view waist for GUI, TUI, plots, and 2D/3D scenes across all four MoonBit targets."
---

# moonsurf

```moonbit
import {
  "moonbitstack/moonsurf",
  "moonbitstack/moonsurf/spec",
  "moonbitstack/moonsurf/ui",
  "moonbitstack/moonsurf/svg",
  "moonbitstack/moonsurf/tty",
}
```

## Unified GUI and TUI Event Routing

`moonsurf/ui` provides one declarative `Node[Msg]` tree, one capture -> target -> bubble event router (`EventCtx::stop_propagation`, `EventCtx::prevent_default`), `KeyMap` shortcuts, four-state `ThemeMode`, and both `PixelEngine` (GUI) and `CellEngine` (TUI).

```moonbit
test {
  let rt = @ui.Runtime::new(
    0,
    fn(n, d) { n + d },
    fn(n) { @ui.button("b", "Hit \{n}").on_click_msg(1) },
    engine=@ui.PixelEngine::new(),
  )
  let vp = @spec.Viewport::new(240.0, 100.0, cols=30, rows=5)
  let svg = @svg.SvgBackend::new(vp)
  ignore(
    try! @moonsurf.run_once(rt, svg, events=[
      @spec.KeyDown(key=@spec.Tab, mods=@spec.Modifiers::none(), repeat=false),
      @spec.KeyDown(key=@spec.Enter, mods=@spec.Modifiers::none(), repeat=false),
    ]),
  )
  assert_eq(rt.model(), 1)
  assert_true(svg.output().contains("<svg"))
}
```

## A11y Tree & BiDi Selection

`A11yTree::from_frame` exports a flat WAI-ARIA tree with deterministic canonical JSON, and `bidi_spans` / `selection_rects` resolve UAX #9 mixed LTR/RTL selection via `moonfont/parley`:

```moonbit
test {
  let order = @spec.logical_to_visual_order("Hi שלום!")
  assert_eq(order.length(), 8)
  let rects = @spec.selection_rects("Hi שלום!", @spec.TextSelection::range(1, 5))
  assert_eq(rects.length(), 2)
}
```

## Key Packages

- `moonsurf/spec`: `Viewport`, `ThemeMode` (`System`/`Light`/`Dark`/`Scheduled`/`HighContrast`), `Event`, `Frame`, `Backend`.
- `moonsurf/ui`: `NodeId`, `FocusRing`, `Palette`, `Theme`, `Style`, `UiEvent`, `EventCtx`, `KeyMap`, `Node[Msg]`, `Runtime[Model, Msg]`, `PixelEngine`, `CellEngine`, `Ui[Msg]`.
- `moonsurf/tty`: DEC 2026 synchronized atomic ANSI diffing (`diff_ansi` returns `""` on unchanged frames).
- `moonsurf/svg`, `moonsurf/record`, `moonsurf/lower`, `moonsurf/store`.
