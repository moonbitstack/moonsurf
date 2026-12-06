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
    "rgb(" + r.to_string() + "," + g.to_string() + "," + b.to_string() + ")"
  } else {
    "rgba(" +
    r.to_string() +
    "," +
    g.to_string() +
    "," +
    b.to_string() +
    "," +
    c.alpha.to_string() +
    ")"
  }
}

///|
/// Render any moonsurf Frame (flattening Semantic, Draw2D, and Cells) into a standalone SVG string.
pub fn render(frame : @spec.Frame) -> String {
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
        let s_attr = paint_stroke(stroke)
        let rx_attr = if radius > 0.0 {
          " rx=\"" + radius.to_string() + "\""
        } else {
          ""
        }
        body.write_string(
          "<rect x=\"" +
          rect.origin.x.to_string() +
          "\" y=\"" +
          rect.origin.y.to_string() +
          "\" width=\"" +
          rect.size.x.to_string() +
          "\" height=\"" +
          rect.size.y.to_string() +
          "\"" +
          rx_attr +
          f_attr +
          s_attr +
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
        let s_attr = paint_stroke(stroke)
        body.write_string(
          "<circle cx=\"" +
          cx.to_string() +
          "\" cy=\"" +
          cy.to_string() +
          "\" r=\"" +
          r.to_string() +
          "\"" +
          f_attr +
          s_attr +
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
        let s_attr = paint_stroke(stroke)
        let d = StringBuilder()
        for op in ops {
          match op {
            MoveTo(x, y) =>
              d.write_string("M" + x.to_string() + " " + y.to_string() + " ")
            LineTo(x, y) =>
              d.write_string("L" + x.to_string() + " " + y.to_string() + " ")
            QuadTo(cx, cy, x, y) =>
              d.write_string(
                "Q" +
                cx.to_string() +
                " " +
                cy.to_string() +
                " " +
                x.to_string() +
                " " +
                y.to_string() +
                " ",
              )
            CubicTo(c1x, c1y, c2x, c2y, x, y) =>
              d.write_string(
                "C" +
                c1x.to_string() +
                " " +
                c1y.to_string() +
                " " +
                c2x.to_string() +
                " " +
                c2y.to_string() +
                " " +
                x.to_string() +
                " " +
                y.to_string() +
                " ",
              )
            Close => d.write_string("Z ")
          }
        }
        body.write_string(
          "<path d=\"" +
          d.to_string().trim().to_owned() +
          "\"" +
          f_attr +
          s_attr +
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
          "<text x=\"" +
          x.to_string() +
          "\" y=\"" +
          y.to_string() +
          "\" font-family=\"" +
          esc(font) +
          "\" font-size=\"" +
          size.to_string() +
          "\" text-anchor=\"" +
          anchor +
          "\" fill=\"" +
          css_color(color) +
          "\">" +
          esc(text) +
          "</text>",
        )
      }
      PushClip(r) => {
        let cid = "clip-" + clip_id.to_string()
        clip_id += 1
        defs.write_string(
          "<clipPath id=\"" +
          cid +
          "\"><rect x=\"" +
          r.origin.x.to_string() +
          "\" y=\"" +
          r.origin.y.to_string() +
          "\" width=\"" +
          r.size.x.to_string() +
          "\" height=\"" +
          r.size.y.to_string() +
          "\"/></clipPath>",
        )
        body.write_string("<g clip-path=\"url(#" + cid + ")\">")
        open_groups += 1
      }
      PopClip | PopTransform =>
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
          "<g transform=\"matrix(" +
          a.to_string() +
          " " +
          b.to_string() +
          " " +
          c.to_string() +
          " " +
          d.to_string() +
          " " +
          e.to_string() +
          " " +
          f.to_string() +
          ")\">",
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
    "<svg xmlns=\"http://www.w3.org/2000/svg\" viewBox=\"0 0 " +
    w.to_string() +
    " " +
    h.to_string() +
    "\" width=\"" +
    w.to_string() +
    "\" height=\"" +
    h.to_string() +
    "\">",
  )
  let ds = defs.to_string()
  if ds.length() > 0 {
    out.write_string("<defs>" + ds + "</defs>")
  }
  out.write_string(
    "<rect width=\"100%\" height=\"100%\" fill=\"" +
    css_color(frame.background) +
    "\"/>",
  )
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
      let id = "grad-" + gid.to_string()
      let def = StringBuilder()
      def.write_string(
        "<linearGradient id=\"" +
        id +
        "\" gradientUnits=\"userSpaceOnUse\" x1=\"" +
        x0.to_string() +
        "\" y1=\"" +
        y0.to_string() +
        "\" x2=\"" +
        x1.to_string() +
        "\" y2=\"" +
        y1.to_string() +
        "\">",
      )
      for st in stops {
        def.write_string(
          "<stop offset=\"" +
          st.offset.to_string() +
          "\" stop-color=\"" +
          css_color(st.color) +
          "\"/>",
        )
      }
      def.write_string("</linearGradient>")
      (" fill=\"url(#" + id + ")\"", Some(def.to_string()))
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
      "\" stroke-width=\"" +
      s.width.to_string() +
      "\" stroke-linecap=\"" +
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
  mut last_svg : String
}

///|
/// Create an SvgBackend.
pub fn SvgBackend::new(vp : @spec.Viewport) -> SvgBackend {
  { vp, last_svg: "", }
}

///|
/// Return the last rendered SVG string.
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
  self.last_svg = render(frame)
}
