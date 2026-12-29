// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// Standard Base64 encoder for Kitty Graphics Protocol payloads.
fn base64_encode(data : Bytes) -> String {
  let table = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
  let buf = StringBuilder()
  let n = data.length()
  let mut i = 0
  while i < n {
    let b0 = data[i].to_int()
    let has1 = i + 1 < n
    let has2 = i + 2 < n
    let b1 = if has1 { data[i + 1].to_int() } else { 0 }
    let b2 = if has2 { data[i + 2].to_int() } else { 0 }
    let triple = (b0 << 16) | (b1 << 8) | b2
    buf.write_char(table[(triple >> 18) & 63].to_int().unsafe_to_char())
    buf.write_char(table[(triple >> 12) & 63].to_int().unsafe_to_char())
    if has1 {
      buf.write_char(table[(triple >> 6) & 63].to_int().unsafe_to_char())
    } else {
      buf.write_char('=')
    }
    if has2 {
      buf.write_char(table[triple & 63].to_int().unsafe_to_char())
    } else {
      buf.write_char('=')
    }
    i += 3
  }
  buf.to_string()
}

///|
/// Encode an RGBA byte buffer into Kitty Graphics Protocol APC frames.
/// Every returned frame is strictly `<= 4096` bytes.
pub fn encode_kitty_graphics(
  rgba : Bytes,
  width : Int32,
  height : Int32,
  image_id~ : Int32 = 1,
  placement_id~ : Int32 = 1,
) -> Array[String] {
  let encoded = base64_encode(rgba)
  let total = encoded.length()
  let max_payload = 3968 // leaves generous headroom for APC headers so frame <= 4096B
  let frames : Array[String] = []
  if total == 0 {
    return frames
  }
  let mut offset = 0
  let mut first = true
  while offset < total {
    let end = if offset + max_payload < total {
      offset + max_payload
    } else {
      total
    }
    let more = if end < total { 1 } else { 0 }
    let chunk = encoded[offset:end].to_owned()
    if first {
      frames.push(
        "\u001b_Ga=T,f=32,s=" +
        width.to_string() +
        ",v=" +
        height.to_string() +
        ",i=" +
        image_id.to_string() +
        ",p=" +
        placement_id.to_string() +
        ",m=" +
        more.to_string() +
        ";" +
        chunk +
        "\u001b\\",
      )
      first = false
    } else {
      frames.push("\u001b_Gm=" + more.to_string() + ";" + chunk + "\u001b\\")
    }
    offset = end
  }
  frames
}

///|
fn write_sixel_rle(buf : StringBuilder, ch_code : Int32, count : Int32) -> Unit {
  if count <= 0 {
    return
  }
  let ch = ch_code.unsafe_to_char()
  if count <= 3 {
    for _ in 0..<count {
      buf.write_char(ch)
    }
  } else {
    buf.write_char('!')
    buf.write_string(count.to_string())
    buf.write_char(ch)
  }
}

///|
/// Encode an RGBA byte buffer as a DEC VT340 Sixel DCS sequence with quantized
/// RGB palette entries and `!<count><char>` run-length compression.
pub fn encode_sixel(
  rgba : Bytes,
  width : Int32,
  height : Int32,
  max_colors~ : Int32 = 16,
) -> String {
  if width <= 0 || height <= 0 {
    return "\u001bPq\u001b\\"
  }
  let limit = if max_colors < 1 {
    1
  } else if max_colors > 256 {
    256
  } else {
    max_colors
  }
  // Build quantized 3-3-2 bucket palette capped at `limit`.
  let palette : Array[(Int32, Int32, Int32)] = []
  let indices : Array[Int32] = Array::make(width * height, 0)
  for y in 0..<height {
    for x in 0..<width {
      let p = (y * width + x) * 4
      let r = if p < rgba.length() { rgba[p].to_int() } else { 0 }
      let g = if p + 1 < rgba.length() { rgba[p + 1].to_int() } else { 0 }
      let b = if p + 2 < rgba.length() { rgba[p + 2].to_int() } else { 0 }
      let qr = (r >> 5) * 36
      let qg = (g >> 5) * 36
      let qb = (b >> 6) * 85
      let mut found = -1
      for ci, entry in palette {
        if entry.0 == qr && entry.1 == qg && entry.2 == qb {
          found = ci
          break
        }
      }
      if found < 0 && palette.length() < limit {
        found = palette.length()
        palette.push((qr, qg, qb))
      } else if found < 0 {
        let mut best_i = 0
        let mut best_d = 1000000
        for ci, entry in palette {
          let dr = entry.0 - r
          let dg = entry.1 - g
          let db = entry.2 - b
          let d = dr * dr + dg * dg + db * db
          if d < best_d {
            best_d = d
            best_i = ci
          }
        }
        found = best_i
      }
      indices[y * width + x] = found
    }
  }
  let buf = StringBuilder()
  buf.write_string("\u001bPq")
  for ci, entry in palette {
    let rp = entry.0 * 100 / 255
    let gp = entry.1 * 100 / 255
    let bp = entry.2 * 100 / 255
    buf.write_string(
      "#" +
      ci.to_string() +
      ";2;" +
      rp.to_string() +
      ";" +
      gp.to_string() +
      ";" +
      bp.to_string(),
    )
  }
  let mut band_y = 0
  while band_y < height {
    for ci in 0..<palette.length() {
      let mut any_on = false
      for x in 0..<width {
        for bit in 0..<6 {
          let y = band_y + bit
          if y < height && indices[y * width + x] == ci {
            any_on = true
            break
          }
        }
        if any_on {
          break
        }
      }
      if !any_on {
        continue
      }
      buf.write_string("#" + ci.to_string())
      let mut run_code = -1
      let mut run_len = 0
      for x in 0..<width {
        let mut mask = 0
        for bit in 0..<6 {
          let y = band_y + bit
          if y < height && indices[y * width + x] == ci {
            mask = mask | (1 << bit)
          }
        }
        let code = 63 + mask
        if code == run_code {
          run_len += 1
        } else {
          write_sixel_rle(buf, run_code, run_len)
          run_code = code
          run_len = 1
        }
      }
      write_sixel_rle(buf, run_code, run_len)
      buf.write_char('$')
    }
    band_y += 6
    if band_y < height {
      buf.write_char('-')
    }
  }
  buf.write_string("\u001b\\")
  buf.to_string()
}

///|
/// Encode an RGBA byte buffer into ANSI 24-bit Unicode upper-half-block (`▀`)
/// fallback text for terminals without Kitty Graphics or Sixel support.
pub fn encode_half_block(rgba : Bytes, width : Int32, height : Int32) -> String {
  if width <= 0 || height <= 0 {
    return ""
  }
  let buf = StringBuilder()
  let mut y = 0
  while y < height {
    if y > 0 {
      buf.write_char('\n')
    }
    for x in 0..<width {
      let p0 = (y * width + x) * 4
      let r0 = if p0 < rgba.length() { rgba[p0].to_int() } else { 0 }
      let g0 = if p0 + 1 < rgba.length() { rgba[p0 + 1].to_int() } else { 0 }
      let b0 = if p0 + 2 < rgba.length() { rgba[p0 + 2].to_int() } else { 0 }
      let y1 = if y + 1 < height { y + 1 } else { y }
      let p1 = (y1 * width + x) * 4
      let r1 = if p1 < rgba.length() { rgba[p1].to_int() } else { 0 }
      let g1 = if p1 + 1 < rgba.length() { rgba[p1 + 1].to_int() } else { 0 }
      let b1 = if p1 + 2 < rgba.length() { rgba[p1 + 2].to_int() } else { 0 }
      buf.write_string(
        "\u001b[38;2;" +
        r0.to_string() +
        ";" +
        g0.to_string() +
        ";" +
        b0.to_string() +
        ";48;2;" +
        r1.to_string() +
        ";" +
        g1.to_string() +
        ";" +
        b1.to_string() +
        "m▀",
      )
    }
    buf.write_string("\u001b[0m")
    y += 2
  }
  buf.to_string()
}
