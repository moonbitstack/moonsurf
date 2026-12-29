// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// One recorded interaction step pairing raw input with the expected frame
/// snapshot and its deterministic 64-bit digest.
#derive(Eq, Debug)
pub(all) struct CassetteStep {
  input : @spec.RawInput
  snapshot : String
  digest : UInt64
}

///|
/// Dual-track deterministic interaction cassette (`RawInput` + `Frame` digests)
/// for cross-target regression replay.
#derive(Eq, Debug)
pub(all) struct Cassette {
  initial_viewport : @spec.Viewport
  steps : Array[CassetteStep]
}

///|
/// Compute a deterministic 64-bit FNV-1a digest of a snapshot string.
pub fn frame_digest(snapshot_text : String) -> UInt64 {
  let mut h : UInt64 = 0xcbf29ce484222325UL
  let prime : UInt64 = 0x100000001b3UL
  for ch in snapshot_text {
    h = (h ^ ch.to_int().to_uint64()) * prime
  }
  h
}

///|
/// Drive `app` through `inputs` and record the resulting `Cassette`.
pub fn[A : @spec.App] record_cassette(
  app : A,
  viewport : @spec.Viewport,
  inputs : Array[@spec.RawInput],
) -> Cassette {
  let steps : Array[CassetteStep] = []
  for raw in inputs {
    let frame = app.step(raw)
    let snap = snapshot(frame)
    steps.push({ input: raw, snapshot: snap, digest: frame_digest(snap), })
  }
  { initial_viewport: viewport, steps, }
}

///|
/// Replay `cassette` against a fresh `app`. Returns an empty array when every
/// frame matches byte-for-byte, or step-indexed structural diffs on mismatch.
pub fn[A : @spec.App] replay_cassette(
  app : A,
  cassette : Cassette,
) -> Array[String] {
  let mismatches : Array[String] = []
  for i, step in cassette.steps {
    let frame = app.step(step.input)
    let actual_snap = snapshot(frame)
    let actual_digest = frame_digest(actual_snap)
    if actual_digest != step.digest || actual_snap != step.snapshot {
      let line_diffs = diff(step.snapshot, actual_snap)
      let detail = if line_diffs.is_empty() {
        "digest mismatch"
      } else {
        line_diffs[0]
      }
      mismatches.push("step " + i.to_string() + ": " + detail)
    }
  }
  mismatches
}
