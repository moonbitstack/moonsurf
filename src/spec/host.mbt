// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// Declarative host side-effect commands emitted in a `Frame` for the window
/// or browser host to execute after presenting.
#derive(Eq, Debug)
pub(all) enum HostCmd {
  CopyText(String)
  ReadClipboard
  WriteClipboardImage(bytes~ : Bytes, mime~ : String)
  OpenUrl(String)
  SetTitle(String)
  SetCursor(Cursor)
  SetImeAllowed(Bool)
  SetImeRect(@moonmath.Rect)
  SetFullscreen(Bool)
  SetMaximized(Bool)
  Announce(String)
  RequestRedraw
  CloseWindow
}
