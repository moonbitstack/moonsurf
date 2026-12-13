// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// Zero-FFI cross-platform window/canvas surface descriptor bridging native
/// desktop hosts (`moonapp` Win32/AppKit/X11/Wayland) and browser canvases
/// (`moonpane`) to `moonwgpu`/`moongfx` swapchains without introducing
/// windowing dependencies into GPU packages or GPU dependencies into windowing.
#derive(Eq, Debug)
pub(all) enum SurfaceHandle {
  Win32(hinstance~ : UInt64, hwnd~ : UInt64)
  AppKit(ns_view~ : UInt64)
  X11(display~ : UInt64, window~ : UInt64)
  Wayland(display~ : UInt64, surface~ : UInt64)
  WebCanvas(selector~ : String)
  Headless
}

///|
pub impl Show for SurfaceHandle with fn output(self, logger) {
  match self {
    Win32(hinstance~, hwnd~) =>
      logger.write_string("Win32(\{hinstance}, \{hwnd})")
    AppKit(ns_view~) => logger.write_string("AppKit(\{ns_view})")
    X11(display~, window~) => logger.write_string("X11(\{display}, \{window})")
    Wayland(display~, surface~) =>
      logger.write_string("Wayland(\{display}, \{surface})")
    WebCanvas(selector~) => logger.write_string("WebCanvas(\{selector})")
    Headless => logger.write_string("Headless")
  }
}

///|
pub extend SurfaceHandle with Show::{output, to_string}

///|
/// Whether this surface handle targets a native desktop windowing backend.
pub fn SurfaceHandle::is_native_desktop(self : SurfaceHandle) -> Bool {
  match self {
    Win32(..) | AppKit(..) | X11(..) | Wayland(..) => true
    WebCanvas(..) | Headless => false
  }
}

///|
/// Declarative host side-effect commands emitted in a `Frame` for the window
/// or browser host to execute after presenting.
#derive(Eq, Debug)
pub(all) enum HostCmd {
  CopyText(String)
  OpenUrl(String)
  SetTitle(String)
  SetCursor(Cursor)
  Announce(String)
  RequestRedraw
  CloseWindow
}
