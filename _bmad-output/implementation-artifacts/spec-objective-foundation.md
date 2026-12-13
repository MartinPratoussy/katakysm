---
title: 'Objective Foundation'
type: 'feature'
created: '2026-12-13'
status: 'done'
baseline_commit: 9a7eaf8916c8cefa4c86a41448862b62385614c9
context:
  - '{project-root}/_bmad-output/planning-artifacts/gdds/gdd-kataklysm-2026-12-13/gdd.md'
  - '{project-root}/_bmad-output/planning-artifacts/gdds/gdd-kataklysm-2026-12-13/game-architecture.md'
---

<frozen-after-approval reason="human-owned intent — do not modify unless human renegotiates">

## Intent

**Problem:** The prototype has no reusable objective, interaction, or sequence foundation, so narrative content would require scene-specific story logic.

**Approach:** Add a small Godot Resource-based objective sequence, a generic interactable contract, and deterministic reset/duplicate-completion guards. Keep survival, wind, and outcomes independent.

## Boundaries & Constraints

**Always:** Preserve existing tornado, player damage, wind, shelter, and scene reset behavior. Use Godot 4/GDScript signals and data Resources. Objective completion must be idempotent and cannot directly win or defeat the run.

**Ask First:** Adding objective types beyond reach and interact, changing damage or shelter rules, or adding persistent objective state.

**Never:** Add external dependencies, multiplayer, persistence, a global event bus, or objective-specific survival logic. Do not implement the full village objective content or HUD presentation in this foundation slice.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Start sequence | Sequence has one or more valid Resources | First objective becomes active and emits `objective_started` once | Empty sequence remains inactive and emits a warning |
| Complete active objective | Matching interactable emits completion | Sequence advances once and emits `objective_completed` | Ignore unknown IDs and duplicate completion |
| Interact twice | Same interactable emits twice | Only one completion is recorded | Idempotent interactable state |
| Complete after run end | Objective completion arrives after won/defeated state | Sequence ignores completion | No new objective advancement |
| Reset sequence | A run restarts | Sequence clears and restarts from its first objective | Stale completion signal cannot advance the reset sequence |
| Invalid target | Resource references missing scene id or target | Objective remains blocked | Push warning/error and preserve safe survival-only behavior |

</frozen-after-approval>

## Code Map

- `game/scripts/objective_resource.gd` -- objective data Resource: ID, type, title, prompt, target ID, optional status.
- `game/scripts/objective_sequence.gd` -- ordered objective lifecycle and idempotent advancement.
- `game/scripts/interactable.gd` -- reusable reach/interact contract and context signal.
- `game/scenes/main.gd` -- sequence wiring and reset integration.
- `game/tests/smoke_test.gd` -- foundation and edge-case regression coverage.

## Tasks & Acceptance

**Execution:**
- [x] `game/scripts/objective_resource.gd` -- add typed objective Resource fields for reach/interact objectives.
- [x] `game/scripts/objective_sequence.gd` -- add start, advance, completion matching, stop/reset, and duplicate guards.
- [x] `game/scripts/interactable.gd` -- add reusable interact availability/completion behavior.
- [x] `game/scenes/main.gd` -- instantiate/wire the foundation and reset it when runs restart.
- [x] `game/tests/smoke_test.gd` -- cover start, completion, duplicate, post-outcome, reset, and invalid-target behavior.

**Acceptance Criteria:**
- Given a sequence with valid Resources, when it starts, then one objective becomes active once.
- Given an active objective, when its matching target completes, then the sequence advances once.
- Given duplicate or unknown completion signals, when they arrive, then the active objective does not advance.
- Given a completed or defeated run, when an objective completion arrives, then it is ignored.
- Given a restart, when reset runs, then the sequence and interactables return to their initial state.

## Spec Change Log

- **Review findings:** Repeated starts, invalid targets, reset registry loss, interactable reuse, and defeat/guard behavior.
- **Amendment:** Added sequence start guard, invalid-target blocking, target registry preservation across run reset, interactable reset on run start, and defeat re-entry guard.
- **Known-bad state avoided:** Duplicate objective starts, missing targets silently activating, stale interactables surviving runs, and late defeat signals overriding outcome.
- **KEEP:** Objective completion remains idempotent and cannot mutate survival, wind, or tornado outcome.

## Design Notes

Keep the first implementation intentionally narrow: reach/interact only. Resources identify targets by stable string IDs; scene nodes subscribe and emit completion to the sequence. The scenario controller owns whether the run is active, while objective state never mutates health or tornado state.

## Verification

**Commands:**
- `godot --headless --path game --editor --quit` -- expected: project imports and parses without errors.
- `godot --headless --path game --script res://tests/smoke_test.gd` -- expected: all smoke checks pass with exit code 0.

## Suggested Review Order

**Objective lifecycle**

- Sequence state and idempotent advancement are the central foundation behavior.
  [`objective_sequence.gd:1`](../../game/scripts/objective_sequence.gd#L1)

- Scene integration resets and stops the objective foundation independently of survival.
  [`main.gd:207`](../../game/scenes/main.gd#L207)

- Generic interactables provide duplicate-safe completion and run reset.
  [`interactable.gd:1`](../../game/scripts/interactable.gd#L1)

**Regression coverage**

- Headless smoke checks cover normal, duplicate, invalid-target, reset, and post-outcome behavior.
  [`smoke_test.gd:243`](../../game/tests/smoke_test.gd#L243)
