///|
/// Accessible SVG export options.
#derive(Eq, Debug)
pub(all) struct SvgConfig {
  emit_aria : Bool
  title : String?
  desc : String?
}

///|
pub fn SvgConfig::default() -> SvgConfig {
  { emit_aria: true, title: None, desc: None, }
}

///|
fn esc(s : String) -> String {
  let buf = StringBuilder()
  for ch in s {
    match ch {
      '&' => buf.write_string("&amp;")
      '<' => buf.write_string("&lt;")
      '>' => buf.write_string("&gt;")
      '"' => buf.write_string("&quot;")
      '\'' => buf.write_string("&#39;")
      _ => buf.write_char(ch)
    }
  }
  buf.to_string()
}

///|
fn css_color(c : @moonrgba.Color) -> String {
  let (r, g, b) = c.rgb8()
  if c.alpha >= 0.999 {
    "rgb(\{r},\{g},\{b})"
  } else {
    "rgba(\{r},\{g},\{b},\{c.alpha})"
  }
}

///|
fn write_aria_group(node : @spec.SemanticNode, buf : StringBuilder) -> Unit {
  let role = @spec.a11y_role_name(node.role)
  buf.write_string("<g id=\"" + esc(node.id) + "\" role=\"" + esc(role) + "\"")
  if node.label.length() > 0 {
    buf.write_string(" aria-label=\"" + esc(node.label) + "\"")
  }
  if node.disabled {
    buf.write_string(" aria-disabled=\"true\"")
  }
  if node.focused {
    buf.write_string(" tabindex=\"0\"")
  }
  buf.write_char('>')
  if node.label.length() > 0 {
    buf.write_string("<title>" + esc(node.label) + "</title>")
  }
  for child in node.children {
    write_aria_group(child, buf)
  }
  buf.write_string("</g>")
}

///|
/// Render any moonsurf Frame into a standalone accessible SVG string.
pub fn render(
  frame : @spec.Frame,
  cfg~ : SvgConfig = SvgConfig::default(),
) -> String {
  let w = frame.viewport.width
  let h = frame.viewport.height
  let defs = StringBuilder()
  let body = StringBuilder()
  let mut grad_id = 0
  let mut clip_id = 0
  let mut open_groups = 0
  let cmds = @lower.flatten(frame)
  for cmd in cmds {
    match cmd {
      Rect(rect~, radius~, fill~, stroke~) => {
        let (f_attr, gdef) = paint_fill(fill, grad_id)
        match gdef {
          Some(d) => {
            defs.write_string(d)
            grad_id += 1
          }
          None => ()
        }
        let rx = if radius > 0.0 { " rx=\"\{radius}\"" } else { "" }
        body.write_string(
          "<rect x=\"\{rect.origin.x}\" y=\"\{rect.origin.y}\" width=\"\{rect.size.x}\" height=\"\{rect.size.y}\"" +
          rx +
          f_attr +
          paint_stroke(stroke) +
          "/>",
        )
      }
      Circle(cx~, cy~, r~, fill~, stroke~) => {
        let (f_attr, gdef) = paint_fill(fill, grad_id)
        match gdef {
          Some(d) => {
            defs.write_string(d)
            grad_id += 1
          }
          None => ()
        }
        body.write_string(
          "<circle cx=\"\{cx}\" cy=\"\{cy}\" r=\"\{r}\"" +
          f_attr +
          paint_stroke(stroke) +
          "/>",
        )
      }
      Path(ops~, fill~, stroke~) => {
        let (f_attr, gdef) = paint_fill(fill, grad_id)
        match gdef {
          Some(d) => {
            defs.write_string(d)
            grad_id += 1
          }
          None => ()
        }
        let d = StringBuilder()
        for op in ops {
          match op {
            MoveTo(x, y) => d.write_string("M\{x} \{y} ")
            LineTo(x, y) => d.write_string("L\{x} \{y} ")
            QuadTo(cx, cy, x, y) => d.write_string("Q\{cx} \{cy} \{x} \{y} ")
            CubicTo(c1x, c1y, c2x, c2y, x, y) =>
              d.write_string("C\{c1x} \{c1y} \{c2x} \{c2y} \{x} \{y} ")
            Close => d.write_string("Z ")
          }
        }
        body.write_string(
          "<path d=\"" +
          d.to_string().trim().to_owned() +
          "\"" +
          f_attr +
          paint_stroke(stroke) +
          "/>",
        )
      }
      TextRun(x~, y~, text~, size~, font~, color~, align~) => {
        let anchor = match align {
          Start => "start"
          Center => "middle"
          End => "end"
        }
        body.write_string(
          "<text x=\"\{x}\" y=\"\{y}\" font-family=\"" +
          esc(font) +
          "\" font-size=\"\{size}\" text-anchor=\"\{anchor}\" fill=\"" +
          css_color(color) +
          "\">" +
          esc(text) +
          "</text>",
        )
      }
      PushClip(r) => {
        let cid = "clip-\{clip_id}"
        clip_id += 1
        defs.write_string(
          "<clipPath id=\"\{cid}\"><rect x=\"\{r.origin.x}\" y=\"\{r.origin.y}\" width=\"\{r.size.x}\" height=\"\{r.size.y}\"/></clipPath>",
        )
        body.write_string("<g clip-path=\"url(#\{cid})\">")
        open_groups += 1
      }
      PushOpacity(alpha) => {
        body.write_string("<g opacity=\"\{alpha}\">")
        open_groups += 1
      }
      PopClip | PopTransform | PopOpacity =>
        if open_groups > 0 {
          body.write_string("</g>")
          open_groups -= 1
        }
      PushTransform(t) => {
        let a = t.linear.c0.x.to_double()
        let b = t.linear.c0.y.to_double()
        let c = t.linear.c1.x.to_double()
        let d = t.linear.c1.y.to_double()
        let e = t.translation.x.to_double()
        let f = t.translation.y.to_double()
        body.write_string(
          "<g transform=\"matrix(\{a} \{b} \{c} \{d} \{e} \{f})\">",
        )
        open_groups += 1
      }
      _ => ()
    }
  }
  while open_groups > 0 {
    body.write_string("</g>")
    open_groups -= 1
  }
  let out = StringBuilder()
  out.write_string(
    "<svg xmlns=\"http://www.w3.org/2000/svg\" viewBox=\"0 0 \{w} \{h}\" width=\"\{w}\" height=\"\{h}\">",
  )
  match cfg.title {
    Some(t) => out.write_string("<title>" + esc(t) + "</title>")
    None =>
      match frame.title {
        Some(t) => out.write_string("<title>" + esc(t) + "</title>")
        None => ()
      }
  }
  match cfg.desc {
    Some(d) => out.write_string("<desc>" + esc(d) + "</desc>")
    None => ()
  }
  let ds = defs.to_string()
  if ds.length() > 0 {
    out.write_string("<defs>" + ds + "</defs>")
  }
  out.write_string(
    "<rect width=\"100%\" height=\"100%\" fill=\"" +
    css_color(frame.background) +
    "\"/>",
  )
  if cfg.emit_aria && !frame.semantic.is_empty() {
    out.write_string("<g role=\"region\" aria-label=\"semantic-tree\">")
    for sem in frame.semantic {
      write_aria_group(sem, out)
    }
    out.write_string("</g>")
  }
  out.write_string(body.to_string())
  out.write_string("</svg>")
  out.to_string()
}

///|
fn paint_fill(fill : @spec.Fill?, gid : Int32) -> (String, String?) {
  match fill {
    None => (" fill=\"none\"", None)
    Some(Solid(c)) => (" fill=\"" + css_color(c) + "\"", None)
    Some(LinearGradient(x0~, y0~, x1~, y1~, stops~)) => {
      let id = "grad-\{gid}"
      let def = StringBuilder()
      def.write_string(
        "<linearGradient id=\"\{id}\" gradientUnits=\"userSpaceOnUse\" x1=\"\{x0}\" y1=\"\{y0}\" x2=\"\{x1}\" y2=\"\{y1}\">",
      )
      for st in stops {
        def.write_string(
          "<stop offset=\"\{st.offset}\" stop-color=\"" +
          css_color(st.color) +
          "\"/>",
        )
      }
      def.write_string("</linearGradient>")
      (" fill=\"url(#\{id})\"", Some(def.to_string()))
    }
    Some(RadialGradient(cx~, cy~, r~, stops~)) => {
      let id = "rgrad-\{gid}"
      let def = StringBuilder()
      def.write_string(
        "<radialGradient id=\"\{id}\" gradientUnits=\"userSpaceOnUse\" cx=\"\{cx}\" cy=\"\{cy}\" r=\"\{r}\">",
      )
      for st in stops {
        def.write_string(
          "<stop offset=\"\{st.offset}\" stop-color=\"" +
          css_color(st.color) +
          "\"/>",
        )
      }
      def.write_string("</radialGradient>")
      (" fill=\"url(#\{id})\"", Some(def.to_string()))
    }
  }
}

///|
fn paint_stroke(stroke : @spec.Stroke?) -> String {
  match stroke {
    None => ""
    Some(s) =>
      " stroke=\"" +
      css_color(s.color) +
      "\" stroke-width=\"\{s.width}\" stroke-linecap=\"" +
      esc(s.cap) +
      "\" stroke-linejoin=\"" +
      esc(s.join) +
      "\""
  }
}

///|
/// SVG backend storing the latest rendered SVG document.
pub struct SvgBackend {
  vp : @spec.Viewport
  cfg : SvgConfig
  mut last_svg : String
}

///|
pub fn SvgBackend::new(
  vp : @spec.Viewport,
  cfg~ : SvgConfig = SvgConfig::default(),
) -> SvgBackend {
  { vp, cfg, last_svg: "", }
}

///|
pub fn SvgBackend::output(self : SvgBackend) -> String {
  self.last_svg
}

///|
pub impl @spec.Backend for SvgBackend with fn name(_) {
  "svg"
}

///|
pub impl @spec.Backend for SvgBackend with fn viewport(self) {
  self.vp
}

///|
pub impl @spec.Backend for SvgBackend with fn present(self, frame) {
  self.last_svg = render(frame, cfg=self.cfg)
}
