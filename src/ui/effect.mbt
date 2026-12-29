///|
/// Declarative Elm-style command emitted by `init` and `update`.
pub enum Cmd[Msg] {
  None
  One(Msg)
  Batch(Array[Cmd[Msg]])
  Host(@spec.HostCmd)
}

///|
pub fn[Msg] Cmd::none() -> Cmd[Msg] {
  None
}

///|
pub fn[Msg] Cmd::of_msg(msg : Msg) -> Cmd[Msg] {
  One(msg)
}

///|
pub fn[Msg] Cmd::host(cmd : @spec.HostCmd) -> Cmd[Msg] {
  Host(cmd)
}

///|
pub fn[Msg] Cmd::batch(cmds : Array[Cmd[Msg]]) -> Cmd[Msg] {
  Batch(cmds)
}

///|
/// Functor map over command messages.
pub fn[A, B] Cmd::map(self : Cmd[A], f : (A) -> B) -> Cmd[B] {
  match self {
    None => None
    One(m) => One(f(m))
    Host(h) => Host(h)
    Batch(xs) => Batch(xs.map(fn(c) { c.map(f) }))
  }
}

///|
/// Collect all pure messages carried by this command tree.
pub fn[Msg] Cmd::to_messages(self : Cmd[Msg]) -> Array[Msg] {
  let out : Array[Msg] = []
  fn go(c : Cmd[Msg], acc : Array[Msg]) -> Unit {
    match c {
      None | Host(_) => ()
      One(m) => acc.push(m)
      Batch(xs) =>
        for x in xs {
          go(x, acc)
        }
    }
  }
  go(self, out)
  out
}

///|
/// Collect all host side-effect commands carried by this command tree.
pub fn[Msg] Cmd::to_host_cmds(self : Cmd[Msg]) -> Array[@spec.HostCmd] {
  let out : Array[@spec.HostCmd] = []
  fn go(c : Cmd[Msg], acc : Array[@spec.HostCmd]) -> Unit {
    match c {
      None | One(_) => ()
      Host(h) => acc.push(h)
      Batch(xs) =>
        for x in xs {
          go(x, acc)
        }
    }
  }
  go(self, out)
  out
}

///|
/// Declarative Elm-style subscription returned by `Program::subscriptions`.
pub enum Sub[Msg] {
  None
  Batch(Array[Sub[Msg]])
  EveryMs(interval_ms~ : Double, on_tick~ : (Double) -> Msg)
  OnAnimationFrame((Double) -> Msg)
  OnKey((@spec.Key, @spec.Modifiers) -> Msg?)
  OnResize((@spec.Viewport) -> Msg)
  OnTheme((@spec.ThemeMode) -> Msg)
}

///|
pub fn[Msg] Sub::none() -> Sub[Msg] {
  None
}

///|
pub fn[Msg] Sub::batch(subs : Array[Sub[Msg]]) -> Sub[Msg] {
  Batch(subs)
}

///|
pub fn[Msg] Sub::every_ms(
  interval_ms : Double,
  on_tick : (Double) -> Msg,
) -> Sub[Msg] {
  EveryMs(interval_ms~, on_tick~)
}

///|
pub fn[Msg] Sub::on_animation_frame(on_frame : (Double) -> Msg) -> Sub[Msg] {
  OnAnimationFrame(on_frame)
}

///|
pub fn[Msg] Sub::on_key(
  handler : (@spec.Key, @spec.Modifiers) -> Msg?,
) -> Sub[Msg] {
  OnKey(handler)
}

///|
pub fn[Msg] Sub::on_resize(handler : (@spec.Viewport) -> Msg) -> Sub[Msg] {
  OnResize(handler)
}

///|
pub fn[Msg] Sub::on_theme(handler : (@spec.ThemeMode) -> Msg) -> Sub[Msg] {
  OnTheme(handler)
}

///|
/// Functor map over subscription messages.
pub fn[A, B] Sub::map(self : Sub[A], f : (A) -> B) -> Sub[B] {
  match self {
    None => None
    Batch(xs) => Batch(xs.map(fn(s) { s.map(f) }))
    EveryMs(interval_ms~, on_tick~) =>
      EveryMs(interval_ms~, on_tick=fn(dt) { f(on_tick(dt)) })
    OnAnimationFrame(g) => OnAnimationFrame(fn(dt) { f(g(dt)) })
    OnKey(g) =>
      OnKey(fn(k, m) {
        match g(k, m) {
          Some(msg) => Some(f(msg))
          None => None
        }
      })
    OnResize(g) => OnResize(fn(vp) { f(g(vp)) })
    OnTheme(g) => OnTheme(fn(tm) { f(g(tm)) })
  }
}

///|
/// Count active leaf subscriptions (useful for leak/lifecycle checks).
pub fn[Msg] Sub::leaf_count(self : Sub[Msg]) -> Int32 {
  match self {
    None => 0
    Batch(xs) => {
      let mut n = 0
      for x in xs {
        n += x.leaf_count()
      }
      n
    }
    _ => 1
  }
}

///|
/// Collect messages triggered by `ev` against active subscription tree `sub`.
pub fn[Msg] fire_sub(
  sub : Sub[Msg],
  ev : @spec.Event,
  dt : Double,
  out : Array[Msg],
) -> Unit {
  match sub {
    None => ()
    Batch(xs) =>
      for x in xs {
        fire_sub(x, ev, dt, out)
      }
    EveryMs(on_tick~, ..) =>
      match ev {
        @spec.Tick(dt=d) => out.push(on_tick(d))
        _ => ()
      }
    OnAnimationFrame(f) =>
      match ev {
        @spec.Tick(dt=d) => out.push(f(if d > 0.0 { d } else { dt }))
        _ => ()
      }
    OnKey(f) =>
      match ev {
        @spec.KeyDown(key~, mods~, ..) =>
          match f(key, mods) {
            Some(m) => out.push(m)
            None => ()
          }
        _ => ()
      }
    OnResize(f) =>
      match ev {
        @spec.Resize(vp) => out.push(f(vp))
        _ => ()
      }
    OnTheme(f) =>
      match ev {
        @spec.ThemeChanged(tm) => out.push(f(tm))
        _ => ()
      }
  }
}
