---
title: 'Tornado Physics Force Tuning'
type: 'bugfix'
created: '2026-12-13'
status: 'done'
baseline_commit: ba29b98830b7169515723ad8cb068803267bdd42
context: []
---

<frozen-after-approval reason="human-owned intent — do not modify unless human renegotiates">

## Intent

**Problem:** Loose props mostly slide instead of lifting and being thrown, even on Hard, and wind has little effect on the exposed player. This makes the tornado feel weak and shelter less important than intended.

**Approach:** Calibrate the bounded wind field and its physics-step application so the peak of a Hard event can visibly lift and throw nearby props, while exposed players feel meaningful push/lift that shelter substantially reduces. Preserve the prototype's arcade physics and difficulty/event rules.

## Boundaries & Constraints

**Always:** Keep forces deterministic, bounded to the existing tornado field, and applied consistently with Godot physics updates. Make Hard peak clearly stronger than Normal and Easy; keep shelter protective; retain player steering and the existing damage/health behavior. Add regression coverage for force direction/strength, lift against gravity, difficulty scaling, and shelter attenuation.

**Ask First:** Changes to event durations, difficulty selection, damage thresholds, player health, structural-collapse rules, or the approved shelter coverage.

**Never:** Add external dependencies, change the scenario, use unbounded force/spawning, or replace arcade physics with a fluid simulation.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Peak Hard, nearby prop | Active Hard event; prop inside the strong-wind zone | Wind acceleration has a meaningful upward component above gravity and a tangential component; prop gains height and lateral speed instead of only sliding. | Keep force bounded; no invalid body state. |
| Difficulty comparison | Same position and phase across Easy, Normal, Hard | Wind strength increases with difficulty; Hard is sufficient to lift nearby props at peak. | Unknown preset continues to warn and use Normal. |
| Exposed vs sheltered player | Same wind and duration; exposure 1.0 vs 0.25 | Shelter reduces wind-driven acceleration to 25% of exposed response without disabling movement. | Preserve health bounds and defeat behavior. |
| Outside wind field / inactive event | Position beyond the existing radius or event stopped | Wind is zero; bodies receive no additional wind acceleration. | No stale force after stop. |

</frozen-after-approval>

## Code Map

- `game/scripts/tornado_controller.gd` -- wind vector, difficulty/phase strength, and continuous prop forces.
- `game/scripts/player_controller.gd` -- player wind acceleration and shelter attenuation.
- `game/scenes/main.gd` -- coordinates player exposure and currently applies wind from the render update.
- `game/tests/smoke_test.gd` -- existing headless regression suite for difficulty, player, and tornado behavior.

## Tasks & Acceptance

**Execution:**
- [x] `game/scripts/tornado_controller.gd` -- tune wind lift and tangential force, and apply continuous prop forces on physics updates -- nearby peak-Hard props must rise and travel without unbounded force.
- [x] `game/scripts/player_controller.gd` and `game/scenes/main.gd` -- tune player wind response and apply it consistently with physics updates -- exposed players should be pushed/lifted while shelter attenuates the effect.
- [x] `game/tests/smoke_test.gd` -- add deterministic checks for field bounds, difficulty scaling, prop lift against gravity, and shelter attenuation -- prevent regression to floor-only sliding or negligible player response.

**Acceptance Criteria:**
- Given an active peak-Hard event and a loose prop in the strong-wind zone, when physics advances, then the prop gains upward velocity against gravity and visible lateral motion.
- Given identical wind and time, when comparing difficulty presets, then Hard produces a stronger wind response than Normal, and Normal stronger than Easy.
- Given an exposed player and a sheltered player under the same wind, when the same simulation interval advances, then shelter reduces wind-driven acceleration to 25% while the exposed player remains controllable.
- Given an inactive event or a body outside the field, when a physics update occurs, then wind contributes no acceleration.
- Given existing damage, health, event, and collapse checks, when the smoke suite runs, then those behaviors remain unchanged and all new physics checks pass.

## Spec Change Log

## Design Notes

Current code scales lift to 0.35 outside the inner 7 units and applies prop forces from `_process`; player wind is multiplied by 0.035 and applied from the main scene's `_process`. The tuning should address the weak vertical response and update timing without broadening the field or changing unrelated gameplay rules.

## Verification

**Commands:**
- `godot --headless --path game --editor --quit` -- expected: project imports and parses without errors.
- `godot --headless --path game --script res://tests/smoke_test.gd` -- expected: all regression and physics checks pass with exit code 0.

**Manual checks:**
- Start Easy, Normal, and Hard; observe nearby props during peak. Hard should lift and throw them visibly, not just slide them.
- Compare exposed movement with shelter; shelter should noticeably reduce wind influence while leaving the player able to move.

## Suggested Review Order

**Physics-step wind delivery**

- Player shelter exposure and wind are sampled on the fixed physics tick.
  [`main.gd:218`](../../game/scenes/main.gd#L218)

- Loose-body forces now run on fixed ticks instead of the render loop.
  [`tornado_controller.gd:89`](../../game/scripts/tornado_controller.gd#L89)

**Wind response**

- Bounded wind balances lift, rotation, and distance falloff.
  [`tornado_controller.gd:109`](../../game/scripts/tornado_controller.gd#L109)

- Player movement preserves environmental drift while retaining direct steering.
  [`player_controller.gd:65`](../../game/scripts/player_controller.gd#L65)

- Player wind acceleration and lift scale with shelter exposure.
  [`player_controller.gd:100`](../../game/scripts/player_controller.gd#L100)

**Regression coverage**

- Physics simulation verifies peak-Hard lift and lateral prop motion.
  [`smoke_test.gd:149`](../../game/tests/smoke_test.gd#L149)

- Wind field bounds and difficulty scaling remain covered.
  [`smoke_test.gd:185`](../../game/tests/smoke_test.gd#L185)

- Shelter attenuation and retained player drift are checked.
  [`smoke_test.gd:217`](../../game/tests/smoke_test.gd#L217)
