///|
/// Spatial hit-test record emitted by a `LayoutEngine` in paint order.
#derive(Eq, Debug)
pub(all) struct HitBox {
  id : NodeId
  bounds : @moonmath.Rect
  focusable : Bool
  disabled : Bool
}

///|
fn[Msg] find_path_into(
  node : Node[Msg],
  target : NodeId,
  acc : Array[(NodeId, Array[Listener[Msg]])],
) -> Bool {
  acc.push((node.id, node.listeners))
  if node.id == target {
    return true
  }
  for child in node.children {
    if find_path_into(child, target, acc) {
      return true
    }
  }
  ignore(acc.pop())
  false
}

///|
fn[Msg] find_node(node : Node[Msg], target : NodeId) -> Node[Msg]? {
  if node.id == target {
    return Some(node)
  }
  for child in node.children {
    match find_node(child, target) {
      Some(found) => return Some(found)
      None => ()
    }
  }
  None
}

///|
fn[Msg] collect_focusable(node : Node[Msg], out : Array[NodeId]) -> Unit {
  if node.focusable && !node.disabled {
    out.push(node.id)
  }
  for child in node.children {
    collect_focusable(child, out)
  }
}

///|
fn hit_test(boxes : Array[HitBox], x : Double, y : Double) -> HitBox? {
  let pt = @moonmath.Vec2::new(Float::from_double(x), Float::from_double(y))
  let mut i = boxes.length() - 1
  while i >= 0 {
    let b = boxes[i]
    if b.bounds.contains(pt) {
      return Some(b)
    }
    i = i - 1
  }
  None
}

///|
fn id_allowed(id : NodeId, trap : Array[NodeId]?) -> Bool {
  match trap {
    None => true
    Some(list) => {
      for a in list {
        if a == id {
          return true
        }
      }
      false
    }
  }
}

///|
/// Select the nearest focusable `HitBox` in cardinal direction `dir` using
/// weighted Euclidean cone projection.
pub fn spatial_next(
  current : NodeId,
  dir : NavDir,
  boxes : ArrayView[HitBox],
  trap : Array[NodeId]?,
) -> NodeId? {
  let mut origin_box : HitBox? = None
  for b in boxes {
    if b.id == current {
      origin_box = Some(b)
      break
    }
  }
  let ob = match origin_box {
    Some(v) => v
    None => return None
  }
  let ox = ob.bounds.min().x.to_double() + ob.bounds.width().to_double() * 0.5
  let oy = ob.bounds.min().y.to_double() + ob.bounds.height().to_double() * 0.5
  let mut best_id : NodeId? = None
  let mut best_score = 1.0e30
  for b in boxes {
    if b.id == current || !b.focusable || b.disabled || !id_allowed(b.id, trap) {
      continue
    }
    let bx = b.bounds.min().x.to_double() + b.bounds.width().to_double() * 0.5
    let by = b.bounds.min().y.to_double() + b.bounds.height().to_double() * 0.5
    let dx = bx - ox
    let dy = by - oy
    let (primary, ortho) = match dir {
      Right => (dx, dy.abs())
      Left => (-dx, dy.abs())
      Down => (dy, dx.abs())
      Up => (-dy, dx.abs())
    }
    if primary <= 0.0 {
      continue
    }
    let score = primary * primary + ortho * ortho * 4.0
    if score < best_score {
      best_score = score
      best_id = Some(b.id)
    }
  }
  best_id
}

///|
fn[Model, Msg] Runtime::default_key_action(
  self : Runtime[Model, Msg],
  tree : Node[Msg],
  fid : NodeId,
  key : @spec.Key,
) -> Unit {
  match (key, find_node(tree, fid)) {
    (@spec.Enter, Some(node)) =>
      match node.kind {
        Input(value~, ..) | TextArea(value~, ..) =>
          ignore(self.dispatch_to(tree, fid, Submit(id=fid, text=value)))
        _ => self.synthesize_activation(tree, fid)
      }
    (@spec.Space, Some(node)) =>
      match node.kind {
        Input(..) | TextArea(..) => ()
        _ => self.synthesize_activation(tree, fid)
      }
    (@spec.Backspace, Some(node)) =>
      match node.kind {
        Input(value~, ..) | TextArea(value~, ..) =>
          if value.length() > 0 {
            let next_val = value[0:value.length() - 1].to_owned()
            ignore(self.dispatch_to(tree, fid, Change(id=fid, text=next_val)))
          }
        _ => ()
      }
    (@spec.Right, Some(node)) =>
      match node.kind {
        Slider(value~, low~, high~) => {
          let next = value + (high - low) * 0.1
          ignore(
            self.dispatch_to(
              tree,
              fid,
              Slide(id=fid, value=if next > high { high } else { next }),
            ),
          )
        }
        _ => ()
      }
    (@spec.Left, Some(node)) =>
      match node.kind {
        Slider(value~, low~, high~) => {
          let next = value - (high - low) * 0.1
          ignore(
            self.dispatch_to(
              tree,
              fid,
              Slide(id=fid, value=if next < low { low } else { next }),
            ),
          )
        }
        _ => ()
      }
    _ => ()
  }
}
