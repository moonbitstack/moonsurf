// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// Incremental accessibility tree patch (AccessKit-style `TreeUpdate`).
#derive(Eq, Debug)
pub(all) struct A11yUpdate {
  root_id : String
  focus_id : String?
  upserted : Array[A11yNode]
  removed : Array[String]
  announcements : Array[String]
}

///|
/// Returns true when the patch introduces no node or focus changes.
pub fn A11yUpdate::is_empty(self : A11yUpdate) -> Bool {
  self.upserted.is_empty() &&
  self.removed.is_empty() &&
  self.announcements.is_empty()
}

///|
/// Compute an incremental `A11yUpdate` transforming `prev` into `next`.
pub fn A11yTree::diff(prev : A11yTree, next : A11yTree) -> A11yUpdate {
  let old_map : Map[String, A11yNode] = Map([])
  for n in prev.nodes {
    old_map[n.id] = n
  }
  let new_ids : Map[String, Bool] = Map([])
  let upserted : Array[A11yNode] = []
  for n in next.nodes {
    new_ids[n.id] = true
    match old_map.get(n.id) {
      Some(old) if old == n => ()
      _ => upserted.push(n)
    }
  }
  let removed : Array[String] = []
  for n in prev.nodes {
    if !new_ids.contains(n.id) {
      removed.push(n.id)
    }
  }
  {
    root_id: next.root_id,
    focus_id: next.focus_id,
    upserted,
    removed,
    announcements: next.announcements.copy(),
  }
}

///|
/// Apply an incremental `A11yUpdate` patch onto this tree.
pub fn A11yTree::apply(self : A11yTree, patch : A11yUpdate) -> A11yTree {
  let removed_set : Map[String, Bool] = Map([])
  for id in patch.removed {
    removed_set[id] = true
  }
  let upsert_map : Map[String, A11yNode] = Map([])
  for n in patch.upserted {
    upsert_map[n.id] = n
  }
  let nodes : Array[A11yNode] = []
  let seen : Map[String, Bool] = Map([])
  for n in self.nodes {
    if removed_set.contains(n.id) {
      continue
    }
    match upsert_map.get(n.id) {
      Some(updated) => nodes.push(updated)
      None => nodes.push(n)
    }
    seen[n.id] = true
  }
  for n in patch.upserted {
    if !seen.contains(n.id) {
      nodes.push(n)
    }
  }
  {
    root_id: patch.root_id,
    focus_id: patch.focus_id,
    announcements: patch.announcements.copy(),
    nodes,
  }
}
